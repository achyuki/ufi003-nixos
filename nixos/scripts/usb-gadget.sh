#!/bin/sh
set -e
G=/sys/kernel/config/usb_gadget/g1
UDC_NAME=ci_hdrc.0

setup() {
    mkdir -p /sys/kernel/config
    ${MOUNTPOINT} -q /sys/kernel/config || ${MOUNT} -t configfs none /sys/kernel/config

    [ -d "$G" ] || mkdir -p "$G"
    cd "$G"

    echo 0x1d6b > idVendor
    echo 0x0104 > idProduct
    echo 0x0100 > bcdDevice
    echo 0x0200 > bcdUSB

    mkdir -p strings/0x409
    echo "a1633843" > strings/0x409/serialnumber
    echo "unknown" > strings/0x409/manufacturer
    echo "ufi003" > strings/0x409/product

    mkdir -p configs/c.1/strings/0x409
    echo "rndis" > configs/c.1/strings/0x409/configuration
    echo 250 > configs/c.1/MaxPower

    mkdir -p functions/rndis.usb0
    [ -e configs/c.1/rndis.usb0 ] || ln -sf functions/rndis.usb0 configs/c.1/
}

log() { echo "gadget: $*" > /dev/kmsg 2>/dev/null || true; }

wait_vbus() {
    i=0
    while [ $i -lt 180 ]; do
        for f in /sys/class/extcon/*/state; do
            [ -r "$f" ] || continue
            st=""
            read -r st < "$f" 2>/dev/null || true
            case "$st" in *USB=1*) log "vbus present"; return 0 ;; esac
        done
        sleep 1
        i=$((i+1))
    done
    log "no vbus after 180s"
    return 1
}

bind() {
    cd "$G"
    [ -e configs/c.1/rndis.usb0 ] || { log "no function in config"; return 1; }
    [ -e /sys/class/udc/$UDC_NAME ] || { log "UDC $UDC_NAME not present (have: $(ls /sys/class/udc 2>/dev/null | tr -d '\n'))"; return 1; }
    echo "" > UDC 2>/dev/null || true
    echo "$UDC_NAME" > UDC
    log "bound to $UDC_NAME"
}

reset() {
    [ -d "$G" ] || exit 0
    echo "" > "$G/UDC" 2>/dev/null || true
}

case "$1" in
    setup) setup ;;
    reset) reset ;;
    bind) bind ;;
    all)
        setup
        wait_vbus || true
        bind
        echo "gadget bound"
        exit 0
        ;;
    *) echo "usage: $0 setup|bind|all" >&2; exit 2 ;;
esac
