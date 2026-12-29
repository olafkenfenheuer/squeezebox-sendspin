#!/bin/sh
echo 2 > /proc/cpu/alignment     # sonst schlaegt die Verschluesselung fehl
export HOME=/etc TZ=CET-1CEST,M3.5.0,M10.5.0/3
# Netzwerkkabel ueberwachen. Ohne Kabel muss eth0 seine Adresse verlieren, sonst
# laufen die Routen weiter darueber und der Server ist per WLAN nicht erreichbar.
# Wird das Kabel im Betrieb eingesteckt, bleibt eine bestehende WLAN-Verbindung
# (Route zum Server weiter ueber eth1): keine Unterbrechung, der Player bleibt in der Gruppe.
PID=/var/run/udhcpc.eth0.pid
NEU=/tmp/sendspin-netzwechsel
SERVER=$(sed 's|.*//||; s|:.*||' /etc/sendspin-url)
# Ereignisprotokoll: bleibt ueber Neustarts erhalten (Flash, deshalb nur bei Ereignissen schreiben)
EV=/etc/sendspin-ereignisse.log
up() { cut -d. -f1 /proc/uptime; }
ev() {
	echo "$(date '+%Y-%m-%d %H:%M:%S') up=$(up)s $*" >>$EV
	if [ "$(wc -c <$EV)" -gt 32768 ]; then tail -n 150 $EV >$EV.neu && mv $EV.neu $EV; fi
}
ev_log() { tail -n 8 /var/log/sendspin.log 2>/dev/null | sed 's/^/    | /' >>$EV; }
restart_client() {
	[ -n "$leise" ] || { ev "Player-Neustart: $1"; ev_log; }
	touch $NEU
	old=$(pidof sendspin-radio)
	killall sendspin-radio 2>/dev/null
	sleep 5
	# haengt der Prozess und reagiert nicht, hart beenden
	[ -n "$old" ] && [ "$(pidof sendspin-radio)" = "$old" ] && killall -9 sendspin-radio 2>/dev/null
}
linked() {  # steht die Verbindung zum Server ueber diese Schnittstelle?
	ip=$(ifconfig $1 | sed -n 's/.*inet addr:\([0-9.]*\).*/\1/p')
	[ -n "$ip" ] && netstat -tn | grep ESTABLISHED | grep -F " $SERVER:8927 " | grep -qF " $ip:"
}
pin() {
	gw=$(route -n | awk '$1 == "0.0.0.0" && $8 == "eth1" { print $2; exit }')
	[ -n "$gw" ] && route add -host $SERVER gw $gw dev eth1 && pinned=1
}
unpin() { [ -n "$pinned" ] && route del -host $SERVER 2>/dev/null; pinned=; }
(
	sleep 8
	ifconfig eth0 up; sleep 4
	boot=1 gone=0 pinned=
	while true; do
		if [ "$(cat /sys/class/net/eth0/carrier 2>/dev/null)" = 1 ]; then
			gone=0
			if ! kill -0 "$(cat $PID 2>/dev/null)" 2>/dev/null; then
				keep=
				[ $boot = 0 ] && linked eth1 && pin && keep=1
				udhcpc -b -i eth0 -p $PID -s /etc/network/udhcpc_action -H SqueezeboxRadio
				# sonst (auch beim Start) die Verbindung neu ueber das Kabel aufbauen
				[ -n "$keep" ] || { sleep 3; restart_client "Netzwerkkabel eingesteckt"; }
			elif [ -n "$pinned" ] && ! linked eth1; then
				unpin    # WLAN-Verbindung ist weg: ab jetzt das Kabel
			fi
		elif ifconfig eth0 | grep -q "inet addr"; then
			gone=$((gone + 1))
			if [ $gone -ge 2 ]; then    # kurze Wackler ignorieren
				used=
				linked eth0 && used=1
				kill "$(cat $PID 2>/dev/null)" 2>/dev/null
				rm -f $PID
				ifconfig eth0 0.0.0.0    # entfernt auch die Routen
				unpin
				[ -n "$used" ] && restart_client "Netzwerkkabel gezogen"
			fi
		fi
		boot=0
		sleep 3
	done
) &
# Verbindung zum Server ueberwachen: nach 3 Minuten ohne Verbindung den Player neu starten,
# danach alle 5 Minuten erneut. Fehlt das WLAN, vorher den Treiber neu laden; hilft das
# zweimal nicht, das Radio neu starten.
connected() {  # selbst aufgebaut (Port 8927) oder vom Server aus (Port 8928)
	netstat -tn | grep ESTABLISHED | grep -qE "[ :]$SERVER:8927 |:8928 +([^ ]*:)?$SERVER:"
}
reachable() {  # ping mit Zeitlimit, erkennt auch eine nur scheinbar bestehende Verbindung
	ping -c 3 $SERVER >/dev/null 2>&1 &
	p=$!
	( sleep 8; kill $p ) >/dev/null 2>&1 &
	k=$!
	wait $p
	rc=$?
	kill $k 2>/dev/null
	return $rc
}
netinfo() {
	echo "Kabel=$(cat /sys/class/net/eth0/carrier 2>/dev/null)" \
		"$(wpa_cli -ieth1 status 2>/dev/null | grep -E '^(wpa_state|ssid|bssid|ip_address)=' | tr '\n' ' ')" \
		"Signal=$(awk '$1 == "eth1:" { print $3, $4 }' /proc/net/wireless 2>/dev/null)"
}
cable() { [ "$(cat /sys/class/net/eth0/carrier 2>/dev/null)" = 1 ]; }
wlan_ip() { ifconfig eth1 2>/dev/null | grep -q "inet addr"; }
wlan_joined() { wpa_cli -ieth1 status 2>/dev/null | grep -q '^wpa_state=COMPLETED'; }
wlan_configured() { grep -q '^[[:space:]]*ssid=' /etc/wpa_supplicant.conf 2>/dev/null; }
wlan_ok() {  # angemeldet, mit Adresse, und der Router antwortet (ping oder wenigstens ARP)
	wlan_joined && wlan_ip || return 1
	gw=$(route -n | awk '$1 == "0.0.0.0" && $8 == "eth1" { print $2; exit }')
	[ -n "$gw" ] || return 1
	ping -c 2 $gw >/dev/null 2>&1 &
	sleep 10
	kill $! 2>/dev/null
	awk -v g=$gw '$1 == g && $3 == "0x2" && $6 == "eth1" { ok = 1 } END { exit !ok }' /proc/net/arp
}
# Der Treiber (AR6000) haengt sich gelegentlich auf und findet dann kein Netz mehr;
# "reassociate" hilft dagegen nicht, nur neu laden.
reload_wlan() {
	kill "$(cat /var/run/udhcpc.eth1.pid 2>/dev/null)" 2>/dev/null
	rm -f /var/run/udhcpc.eth1.pid
	ifconfig eth1 0.0.0.0 2>/dev/null
	# sonst haelt ifup in wpa_action eth1 fuer eingerichtet und startet kein DHCP
	sed '/^eth1=/d' /var/run/ifstate >/tmp/ifstate.neu && cat /tmp/ifstate.neu >/var/run/ifstate
	( /etc/init.d/wlan stop; sleep 2; /etc/init.d/wlan start ) >/tmp/wlan-reload.log 2>&1 </dev/null &
	n=0
	while [ $n -lt 20 ]; do    # hoechstens 60 s, das Entladen kann haengen
		sleep 3
		n=$((n + 1))
		wlan_joined && wlan_ip && return 0
	done
	return 1
}
watch_server() {
	# nur mit IP-Adresse pruefbar (netstat zeigt keine Namen)
	case $SERVER in ''|*[!0-9.]*) ev "Ueberwachung aus: Server ist keine IP-Adresse"; return ;; esac
	since= next= pings= had_wlan= tries=0 leise= laut_ab=0
	sleep 60
	while true; do
		ok= ping_ok=
		reachable && ping_ok=1 pings=1
		# Antwortet der Server grundsaetzlich nicht auf ping, zaehlt nur die TCP-Verbindung
		connected && { [ -n "$ping_ok" ] || [ -z "$pings" ]; } && ok=1
		if [ -n "$ok" ]; then
			[ -n "$since" ] && ev "Server wieder verbunden nach $(($(up) - since))s"
			since= tries=0 leise=
			cable || had_wlan=1
		elif [ -z "$since" ]; then
			since=$(up) next=$(($(up) + 180)) laut_ab=0
			ev "Server-Verbindung weg (ping=${ping_ok:-0}) $(netinfo)"
		elif [ $(up) -ge $next ]; then
			next=$(($(up) + 300))
			# die erste Viertelstunde ausfuehrlich, danach nur stuendlich (Flash schonen,
			# und der Beginn des Ausfalls soll im Protokoll stehen bleiben)
			leise=1
			if [ $(($(up) - since)) -lt 900 ] || [ $(up) -ge $laut_ab ]; then
				leise= laut_ab=$(($(up) + 3600))
			fi
			[ -n "$leise" ] || ev "Seit $(($(up) - since))s ohne Server (ping=${ping_ok:-0}) $(netinfo)"
			if [ -z "$ping_ok" ] && ! cable && wlan_configured && ! wlan_ok; then
				# Neustart nur, wenn das WLAN seit dem Start schon einmal ging, und
				# hoechstens einmal pro Stunde: sonst liegt es eher am Access Point
				if [ $tries -ge 2 ] && [ -n "$had_wlan" ] && [ $(up) -ge 3600 ]; then
					ev "WLAN-Treiber $tries mal neu geladen ohne Erfolg, starte das Radio neu"
					sync
					reboot
					sleep 60
					reboot -f
				fi
				tries=$((tries + 1))
				[ -n "$leise" ] || ev "WLAN-Treiber neu laden"
				if reload_wlan; then ev "WLAN wieder da"
				else [ -n "$leise" ] || ev "WLAN weiter weg $(netinfo)"; fi
			fi
			restart_client "keine Server-Verbindung"
		fi
		sleep 30
	done
}
ev "Start, Version $(cat /etc/sendspin-version 2>/dev/null || echo unbekannt)"
watch_server &
WATCH=$!
[ -x /etc/sendspin-mixer.sh ] && /etc/sendspin-mixer.sh >/dev/null 2>&1
fails=0
while [ $fails -lt 5 ]; do
	start=$(cut -d. -f1 /proc/uptime)
	/usr/bin/sendspin-radio -u "$(cat /etc/sendspin-url)" "$(cat /etc/sendspin-name 2>/dev/null || echo Radio)" >/var/log/sendspin.log 2>&1
	rc=$?
	if [ -f $NEU ]; then
		rm -f $NEU    # gewollter Neustart zaehlt nicht als Absturz
	else
		ev "Player beendet (Code $rc) nach $(($(up) - start))s"
		ev_log
		[ $(($(cut -d. -f1 /proc/uptime) - start)) -lt 60 ] && fails=$((fails + 1)) || fails=0
	fi
	sleep 3
done
# Client stuerzt wiederholt ab: zurueck zur Originaloberflaeche
ev "Player stuerzt wiederholt ab, starte Originaloberflaeche"
kill $WATCH 2>/dev/null
rm -f /var/run/squeezeplay.pid
/etc/init.d/squeezeplay start
