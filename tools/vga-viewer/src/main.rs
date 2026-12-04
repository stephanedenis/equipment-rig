// vga-viewer — affiche /dev/videoN (VGA-USB) et décode le texte par OCR (ocrs, pur Rust).
// Palette VGA 16 couleurs (EGA/IBM), OCR sur l'image d'origine agrandie x2.
use anyhow::{Context, Result};
use font8x8::{UnicodeFonts, BASIC_FONTS};
use minifb::{Key, Window, WindowOptions};
use ocrs::{OcrEngine, OcrEngineParams};
use rten::Model;
use rten_tensor::{AsView, NdTensor};
use std::sync::mpsc::{channel, Receiver, Sender};
use std::thread;
use std::time::Duration;
use v4l::buffer::Type;
use v4l::io::traits::CaptureStream;
use v4l::prelude::*;
use v4l::video::Capture;
use v4l::FourCC;

const W: usize = 800;
const H: usize = 600;
const PANEL: usize = 320;
const WIN_W: usize = W + PANEL;
const WIN_H: usize = H;
const WARMUP: u64 = 20;
const OCR_SCALE: usize = 2;

// Palette VGA/EGA standard (16 couleurs, 0xAA = 170, 0x55 = 85).
const VGA: [(u8, u8, u8); 16] = [
    (0, 0, 0), (0, 0, 170), (0, 170, 0), (0, 170, 170),
    (170, 0, 0), (170, 0, 170), (170, 85, 0), (170, 170, 170),
    (85, 85, 85), (85, 85, 255), (85, 255, 85), (85, 255, 255),
    (255, 85, 85), (255, 85, 255), (255, 255, 85), (255, 255, 255),
];

fn vga_lut() -> Vec<[u8; 3]> {
    let mut lut = Vec::with_capacity(32768);
    for r in 0..32usize {
        for g in 0..32usize {
            for b in 0..32usize {
                let (rr, gg, bb) = ((r * 8 + 4) as i32, (g * 8 + 4) as i32, (b * 8 + 4) as i32);
                let mut best = VGA[0];
                let mut bd = i32::MAX;
                for &(pr, pg, pb) in VGA.iter() {
                    let d = (rr - pr as i32).pow(2) + (gg - pg as i32).pow(2) + (bb - pb as i32).pow(2);
                    if d < bd { bd = d; best = (pr, pg, pb); }
                }
                lut.push([best.0, best.1, best.2]);
            }
        }
    }
    lut
}

fn yuyv_to_rgb(data: &[u8]) -> Vec<u8> {
    let mut out = vec![0u8; W * H * 3];
    for y in 0..H {
        for x in (0..W).step_by(2) {
            let i = (y * W + x) * 2;
            if i + 3 >= data.len() { break; }
            let y0 = data[i] as i32; let u = data[i + 1] as i32;
            let y1 = data[i + 2] as i32; let v = data[i + 3] as i32;
            for (k, yy) in [y0, y1].iter().enumerate() {
                let c = yy - 16; let d = u - 128; let e = v - 128;
                let r = ((298 * c + 409 * e + 128) >> 8).clamp(0, 255) as u8;
                let g = ((298 * c - 100 * d - 208 * e + 128) >> 8).clamp(0, 255) as u8;
                let b = ((298 * c + 516 * d + 128) >> 8).clamp(0, 255) as u8;
                let j = (y * W + x + k) * 3;
                out[j] = r; out[j + 1] = g; out[j + 2] = b;
            }
        }
    }
    out
}

fn draw_text(buf: &mut [u32], x0: usize, y0: usize, s: &str) {
    let mut x = x0; let mut y = y0;
    for ch in s.chars() {
        if let Some(glyph) = BASIC_FONTS.get(ch) {
            for (gy, row) in glyph.iter().enumerate() {
                for gx in 0..8 {
                    if row & (1 << gx) != 0 {
                        let px = x + gx; let py = y + gy;
                        if px < WIN_W && py < WIN_H { buf[py * WIN_W + px] = 0xFFFFFF; }
                    }
                }
            }
        }
        x += 8;
        if x + 8 > WIN_W { x = x0; y += 10; }
    }
}

fn wrap(s: &str, n: usize) -> Vec<String> {
    let mut out = Vec::new();
    let mut cur = String::new();
    for w in s.split_whitespace() {
        if cur.len() + w.len() + 1 > n && !cur.is_empty() { out.push(cur); cur = String::new(); }
        if !cur.is_empty() { cur.push(' '); }
        cur.push_str(w);
    }
    if !cur.is_empty() { out.push(cur); }
    out
}

fn main() -> Result<()> {
    let path = std::env::args().nth(1).unwrap_or_else(|| "/dev/video5".into());
    let models = std::env::args().nth(2).unwrap_or_else(|| "models".into());
    let lut = vga_lut();

    let (tx_frame, rx_frame): (Sender<Vec<u8>>, Receiver<Vec<u8>>) = channel();
    let (tx_text, rx_text): (Sender<String>, Receiver<String>) = channel();
    thread::spawn(move || {
        let load = |name: &str| -> Option<Model> {
            let data = std::fs::read(format!("{models}/{name}")).ok()?;
            Model::load(&data).ok()
        };
        let engine = match (load("text-detection.rten"), load("text-recognition.rten")) {
            (Some(d), Some(r)) => OcrEngine::new(OcrEngineParams {
                detection_model: Some(d), recognition_model: Some(r), ..Default::default()
            }).ok(),
            _ => None,
        };
        let engine = match engine {
            Some(e) => e,
            None => { let _ = tx_text.send("ERREUR: modeles OCR introuvables".into()); return; }
        };
        let w2 = W * OCR_SCALE; let h2 = H * OCR_SCALE;
        while let Ok(rgb) = rx_frame.recv() {
            let mut data = vec![0f32; 3 * w2 * h2];
            for y in 0..h2 {
                for x in 0..w2 {
                    let si = ((y / OCR_SCALE) * W + (x / OCR_SCALE)) * 3;
                    let di = y * w2 + x;
                    data[di] = rgb[si] as f32 / 255.0;
                    data[w2 * h2 + di] = rgb[si + 1] as f32 / 255.0;
                    data[2 * w2 * h2 + di] = rgb[si + 2] as f32 / 255.0;
                }
            }
            let tensor = NdTensor::from_data([3, h2, w2], data);
            let input = match engine.prepare_input(tensor.view()) { Ok(i) => i, Err(_) => continue };
            let text = engine.get_text(&input).unwrap_or_default();
            let _ = tx_text.send(text);
        }
    });

    let mut dev = Device::with_path(&path).with_context(|| format!("ouverture {path}"))?;
    let mut fmt = dev.format()?;
    fmt.width = W as u32; fmt.height = H as u32; fmt.fourcc = FourCC::new(b"YUYV");
    let _ = dev.set_format(&fmt);
    let mut stream = MmapStream::with_buffers(&dev, Type::VideoCapture, 4).context("stream V4L2")?;

    let mut window = Window::new("VGA + OCR (palette VGA 16)", WIN_W, WIN_H, WindowOptions::default())?;
    let mut buf = vec![0u32; WIN_W * WIN_H];
    let mut text = String::from("OCR en attente...");
    let mut n: u64 = 0;
    while window.is_open() && !window.is_key_down(Key::Escape) {
        let (frame, _) = stream.next().context("frame V4L2")?;
        n += 1;
        if n <= WARMUP { continue; }
        let rgb_orig = yuyv_to_rgb(frame);
        if n % 45 == 0 { let _ = tx_frame.send(rgb_orig.clone()); }
        for y in 0..H {
            for x in 0..W {
                let j = (y * W + x) * 3;
                let idx = (((rgb_orig[j] as usize) >> 3) << 10)
                    | (((rgb_orig[j + 1] as usize) >> 3) << 5)
                    | ((rgb_orig[j + 2] as usize) >> 3);
                let c = lut[idx];
                buf[y * WIN_W + x] = ((c[0] as u32) << 16) | ((c[1] as u32) << 8) | (c[2] as u32);
            }
        }
        for y in 0..H { for x in W..WIN_W { buf[y * WIN_W + x] = 0x1E1E1E; } }
        if let Ok(t) = rx_text.try_recv() { text = t; }
        let mut y = 10;
        for line in wrap(&text, 38).iter().take(44) { draw_text(&mut buf, W + 8, y, line); y += 10; }
        window.update_with_buffer(&buf, WIN_W, WIN_H)?;
        thread::sleep(Duration::from_millis(5));
    }
    Ok(())
}
