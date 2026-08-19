.PHONY: test deb appimage checksums
test:
	python3 -m py_compile dsm.py manager.py meta.py
	python3 tests/test_smoke.py
deb:
	chmod +x packaging/build-deb.sh
	./packaging/build-deb.sh
appimage:
	chmod +x packaging/build-appimage.sh
	./packaging/build-appimage.sh
checksums:
	chmod +x packaging/checksums.sh
	./packaging/checksums.sh
