.PHONY: install uninstall check

install:
	./install.sh

install-panel:
	./install.sh --add-to-panel

uninstall:
	./uninstall.sh

check:
	bash -n install.sh uninstall.sh
	python3 -m py_compile src/data-usage-today src/data-limit src/data-usage-applet
	@rm -rf src/__pycache__
	@echo "Checks passed."
