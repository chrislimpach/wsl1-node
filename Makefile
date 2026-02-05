# WSL1 Node.js Patcher - Makefile
# Install/uninstall APT hooks for automatic Node.js patching

DESTDIR =
PREFIX = /usr/local
LIBEXECDIR = $(PREFIX)/libexec/wsl1-node
APTCONFDIR = /etc/apt/apt.conf.d

INSTALL = install
INSTALL_PROGRAM = $(INSTALL) -m 0755
INSTALL_DATA = $(INSTALL) -m 0644

.PHONY: all install uninstall clean

all:
	@echo "Run 'make install' to install the Node.js patcher."
	@echo "Run 'make uninstall' to remove it."

install:
	@echo "Installing WSL1 Node.js patcher..."
	@command -v envsubst >/dev/null 2>&1 || { echo "ERROR: envsubst not found. Install gettext-base package." >&2; exit 1; }
	$(INSTALL) -d $(DESTDIR)$(LIBEXECDIR)
	$(INSTALL_PROGRAM) patch-node.sh $(DESTDIR)$(LIBEXECDIR)/patch-node.sh
	$(INSTALL_PROGRAM) patch-node.py $(DESTDIR)$(LIBEXECDIR)/patch-node.py
	$(INSTALL) -d $(DESTDIR)$(APTCONFDIR)
	INSTALL_DIR=$(DESTDIR)$(LIBEXECDIR) envsubst < 99-patch-wsl1-node.in > $(DESTDIR)$(APTCONFDIR)/99-patch-wsl1-node
	chmod 0644 $(DESTDIR)$(APTCONFDIR)/99-patch-wsl1-node
	@echo "Installation complete."
	@echo ""
	@echo "The Node.js patcher is now active. It will automatically patch"
	@echo "the Node.js binary whenever it is installed or updated via APT."
	@echo ""
	@if command -v node >/dev/null 2>&1 ; then \
		echo "Node.js is currently installed. To apply the WSL1 patch, run:"; \
		echo "  sudo apt reinstall nodejs"; \
	fi

uninstall:
	@echo "Uninstalling WSL1 Node.js patcher..."
	@# Remove APT configuration first
	rm -f $(DESTDIR)$(APTCONFDIR)/99-patch-wsl1-node
	@# Remove installed scripts
	rm -f $(DESTDIR)$(LIBEXECDIR)/patch-node.sh
	rm -f $(DESTDIR)$(LIBEXECDIR)/patch-node.py
	@# Try to remove directory if empty
	@rmdir $(DESTDIR)$(LIBEXECDIR) 2>/dev/null || true
	@# Remove any diversion if it exists
	@if dpkg-divert --list /usr/bin/node | grep -q "." ; then \
		echo "Removing dpkg diversion for /usr/bin/node..."; \
		dpkg-divert --remove --rename /usr/bin/node; \
	fi
	@echo "Uninstallation complete."

clean:
	@# Nothing to clean in this project
	@true
