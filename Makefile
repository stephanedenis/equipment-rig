SHELL := /bin/bash
.DEFAULT_GOAL := help

SCRIPTS := $(CURDIR)/scripts

# User-supplied arguments, e.g. `make setup ARGS=--dry-run`, `make power ACTION=on`
ARGS ?=
ACTION ?=
NAME ?=
CMD ?=
TIMEOUT ?= 180
LINES ?= 120

.PHONY: help doctor render keys image publish setup deploy leases status ssh logs \
        reboot wait power ansible ansible-check lint clean distclean new check slots

help: ## Show this help
	@printf '\n  equipment-rig — GW-B856D diskless FPGA lab\n\n'
	@grep -hE '^[a-zA-Z_-]+:.*?## ' $(MAKEFILE_LIST) \
	  | awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[1m%-14s\033[0m %s\n", $$1, $$2}'
	@printf '\n  Typical sequence:\n'
	@printf '    make keys && make image        # build the diskless rootfs (rootless)\n'
	@printf '    sudo make setup                # configure Hauru (NIC, DHCP/TFTP, NFS, NAT)\n'
	@printf '    sudo make publish              # install image + kernel into /srv/rig\n'
	@printf '    make leases                    # find the rig MAC, set RIG_MAC\n'
	@printf '    make render && sudo make deploy\n'
	@printf '    make wait && make ssh\n\n'

doctor: ## Read-only health check of Hauru and the published image
	@$(SCRIPTS)/doctor.sh

render: ## Render host configs (dnsmasq, exports, PXE menu, Ansible inventory)
	@$(SCRIPTS)/render.sh

keys: ## Generate the SSH key used from Hauru to the rig
	@$(SCRIPTS)/keys.sh

image: ## Build the diskless rootfs + kernel in Docker (no root required)
	@$(SCRIPTS)/build-image.sh

publish: ## Install the built image into /srv/rig (needs root)
	@$(SCRIPTS)/publish-image.sh

setup: ## Configure Hauru as PXE/NFS server (needs root; ARGS=--dry-run)
	@$(SCRIPTS)/setup-host.sh $(ARGS)

deploy: ## setup + publish in one go (needs root)
	@if [ "$$(id -u)" -ne 0 ]; then \
	    echo "run: sudo make deploy"; exit 1; \
	fi
	@$(SCRIPTS)/setup-host.sh $(ARGS)
	@$(SCRIPTS)/publish-image.sh

leases: ## Show DHCP leases on the lab segment
	@$(SCRIPTS)/leases.sh

slots: ## Inventaire PCIe du rig (slots, LnkCap/LnkSta) via SSH
	@RIG_SSH_STDIN=1 $(SCRIPTS)/rigctl.sh ssh "bash -s -- $(ARGS)" < $(SCRIPTS)/slots_pcie.sh

status: ## Ping and query the rig
	@$(SCRIPTS)/rigctl.sh status

ssh: ## Open a shell on the rig (CMD='rig-info; df -h' for one command)
	@if [ -n "$(CMD)" ]; then \
		$(SCRIPTS)/rigctl.sh ssh "$(CMD)"; \
	else \
		$(SCRIPTS)/rigctl.sh ssh; \
	fi

logs: ## Show the rig boot log (LINES=120)
	@$(SCRIPTS)/rigctl.sh logs $(LINES)

reboot: ## Reboot the rig (ephemeral root: all local changes are lost)
	@$(SCRIPTS)/rigctl.sh reboot

wait: ## Wait until the rig accepts SSH (TIMEOUT=180)
	@$(SCRIPTS)/rigctl.sh wait $(TIMEOUT)

power: ## Remote power via power/hook (ACTION=on|off|cycle|status)
	@$(SCRIPTS)/rigctl.sh power $(ACTION)

ansible: ## Provision the rig with Ansible (needs ansible-core on Hauru)
	@$(SCRIPTS)/render.sh >/dev/null
	@ANSIBLE_CONFIG=ansible/ansible.cfg ansible-playbook \
	    -i build/ansible/hosts.yml ansible/playbooks/site.yml $(ARGS)

ansible-check: ## Ansible syntax check
	@$(SCRIPTS)/render.sh >/dev/null
	@ANSIBLE_CONFIG=ansible/ansible.cfg ansible-playbook --syntax-check \
	    -i build/ansible/hosts.yml ansible/playbooks/site.yml

lint: render ## shellcheck + yamllint + ansible-lint (renders configs first)
	@$(SCRIPTS)/lint.sh

check: ## lint + doctor
	@$(MAKE) --no-print-directory lint
	@$(MAKE) --no-print-directory doctor

new: ## Scaffold an experiment (NAME=my-project)
	@$(SCRIPTS)/new-experiment.sh "$(NAME)"

clean: ## Remove rendered and built artifacts (keeps secrets and images)
	@rm -rf "$(CURDIR)/build"
	@printf 'removed build/\n'

distclean: clean ## clean + remove the generated SSH public key
	@rm -f "$(CURDIR)/image/keys/authorized_keys"
	@printf 'removed image/keys/authorized_keys\n'
