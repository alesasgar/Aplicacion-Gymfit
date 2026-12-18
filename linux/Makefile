# checkinstall ejecuta «make install» y registra en el paquete .deb
# todos los ficheros que se copian aquí.
PREFIX ?= /opt/gymfit-manager

install:
	install -d $(PREFIX) /usr/bin /usr/share/applications
	install -m 644 GymFitManager.jar $(PREFIX)/GymFitManager.jar
	install -m 644 gymfit.png $(PREFIX)/gymfit.png
	install -m 755 gymfit-manager /usr/bin/gymfit-manager
	install -m 644 gymfit-manager.desktop /usr/share/applications/gymfit-manager.desktop
