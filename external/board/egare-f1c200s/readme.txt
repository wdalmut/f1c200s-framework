EGARE F1C200S — boot da SD card o da SPI NAND
=============================================

Board con lo stesso SoC della FTVOGUE F1C200S, costruita a parte per
confrontarla con quella. Questa directory contiene solo le differenze; il
resto (patch SPL, fragment di base, U-Boot) viene da ../ftvogue-f1c200s/.

  dts/allwinner/suniv-f1c200s-egare.dts
                   DTS Lctech Pi + console su uart0 (PE0/PE1), uart1 con
                   RTS/CTS (PA0-PA3), uart2 (PD13/PD14), i2c0 su
                   PE11/PE12 + EEPROM a 0x50 (celle nvmem del record
                   v1.0), i2c1 (PD5/PD6), i2c2 (PD15/PD16), spi1
                   (PE7-PE10), PWM canale 1 (PE6), nomi GPIO0..7, MUSB in
                   host e PE4 (USB_SEL) alto verso il LAN9512, nodo del
                   LAN9512 (ethernet0) con il MAC dall'EEPROM
  linux.fragment   applicato dopo quello FTVOGUE: CONFIG_EEPROM_AT24,
                   smsc95xx (LAN9512), usbmon
  uboot.fragment   applicato dopo quello FTVOGUE: console su uart0
                   (CONS_INDEX=1) e bootcmd con il DTB di questa board
  uboot/suniv-f1c200s-egare-u-boot.dtsi
                   accodato al DT U-Boot Lctech: serial0 = uart0
  genimage.cfg     layout dell'immagine SD (copia FTVOGUE, altro DTB)
  post-build.sh    scrive in /var/lib/fakeclock la data della build
  rootfs_overlay/  S00fakeclock (ora salvata fra un avvio e l'altro),
                   S49ntpd e /etc/ntp.conf, hook udhcpc che riavvia ntpd

La riga del bootcmd in uboot.fragment e genimage.cfg devono restare uguali a
quelli FTVOGUE a parte il nome del DTB: lo controlla la CI.

Console: UART0 del connettore SODIMM (pin 205/207, uart0 su PE0/PE1),
115200 8N1, non UART1 come sulla FTVOGUE.

Sempre con O=output-egare, altrimenti si sovrascrive la build FTVOGUE:

  make O=output-egare egare_f1c200s_defconfig
  make O=output-egare
  make O=output-egare check

SD:

  sudo dd if=output-egare/images/sdcard.img of=/dev/sdX bs=1M conv=fsync status=progress

SPI NAND (W25N02KV, 256 MiB), board in FEL:

  ./docs/flash-nand.sh output-egare/images

EEPROM di identificazione (schema v1.0, docs/EEPROM-ID.md):

  som-id show
  som-id write --product 0x0001 --rev 1 --ram 64 \
    --serial "$(som-id serial MA264800017)" --mac0 02:00:00:00:00:01 --allow-local
  som-id verify --allow-local
  hexdump -C /sys/bus/i2c/devices/0-0050/eeprom

GPIO del connettore (libgpiod):

  gpioinfo
  gpioset -c gpiochip0 GPIO3=1

Ethernet (LAN9512, MAC dall'EEPROM): in DHCP da solo all'avvio
(S40network, /etc/network/interfaces). Ora da NTP (ntpd di BusyBox,
S49ntpd, server in /etc/ntp.conf). Senza RTC, fra un avvio e l'altro l'ora
sta in /var/lib/fakeclock (S00fakeclock, come fake-hwclock): al boot riparte
da li', indietro del tempo passato da spenta, e ntpd la corregge. ntpd la
risalva ogni 11 minuti, S00fakeclock allo spegnimento; il primo valore e' la
data della build (post-build.sh).

  ip a show eth0
  ifdown eth0 && ifup eth0
  ntpd -d -n -q          # una sincronizzazione a mano, verbosa
  date
  /etc/init.d/S00fakeclock save   # salva subito, prima di staccare la corrente
  date -u -d @"$(cat /var/lib/fakeclock)"

TLS (OpenSSL 3, certificati CA in /etc/ssl/certs) e curl; serve l'ora
giusta, altrimenti i certificati risultano "not yet valid":

  curl -sSv https://example.com -o /dev/null
  openssl s_client -connect test.mosquitto.org:8886 -brief </dev/null

Su test.mosquitto.org la 8886 ha un certificato Let's Encrypt; la 8883 e'
firmata dalla CA privata di Mosquitto e con il solo bundle di sistema da'
"unable to get local issuer certificate" (serve -CAfile mosquitto.org.crt).

Fatti verificati e stato delle prove: docs/EGARE-F1C200S.md.
