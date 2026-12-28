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
	ev "Player-Neustart: $1"
	ev_log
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
# Verbindung zum Server ueberwachen: nach 3 Minuten ohne Verbindung WLAN neu anmelden
# und den Player neu starten, danach alle 5 Minuten erneut.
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
watch_server() {
	# nur mit IP-Adresse pruefbar (netstat zeigt keine Namen)
	case $SERVER in ''|*[!0-9.]*) ev "Ueberwachung aus: Server ist keine IP-Adresse"; return ;; esac
	since= next= pings=
	sleep 60
	while true; do
		ok= ping_ok=
		reachable && ping_ok=1 pings=1
		# Antwortet der Server grundsaetzlich nicht auf ping, zaehlt nur die TCP-Verbindung
		connected && { [ -n "$ping_ok" ] || [ -z "$pings" ]; } && ok=1
		if [ -n "$ok" ]; then
			[ -n "$since" ] && ev "Server wieder verbunden nach $(($(up) - since))s"
			since=
		elif [ -z "$since" ]; then
			since=$(up) next=$(($(up) + 180))
			ev "Server-Verbindung weg (ping=${ping_ok:-0}) $(netinfo)"
		elif [ $(up) -ge $next ]; then
			next=$(($(up) + 300))
			ev "Seit $(($(up) - since))s ohne Server (ping=${ping_ok:-0}) $(netinfo)"
			if [ -z "$ping_ok" ] && [ "$(cat /sys/class/net/eth0/carrier 2>/dev/null)" != 1 ]; then
				ev "WLAN neu anmelden"
				wpa_cli -ieth1 reassociate >/dev/null 2>&1
				sleep 15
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
