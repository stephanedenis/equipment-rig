# Remote power control

The GW-B856D is a mining board: it has no BMC, no IPMI, and usually no working
wake-on-LAN after a hard power loss. Remote power therefore goes through a
switched socket (Tasmota, Shelly, ESPHome, Home Assistant, a managed PDU...).

`rigctl.sh` calls `power/hook` with one argument:

| action   | expected behaviour                       |
|----------|------------------------------------------|
| `on`     | close the relay / power the rig on       |
| `off`    | open the relay                           |
| `cycle`  | off, wait 5 s, on                        |
| `status` | print the relay state, exit 0 if on      |

Install it locally (never committed):

```sh
cp power/hook.example.sh power/hook
chmod +x power/hook
make power ACTION=status
```

`power/hook` is git-ignored so credentials and LAN-specific URLs stay out of
the repository.
