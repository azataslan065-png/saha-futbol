# Firebase Realtime Database canlı akışı (REST + Server-Sent Events). Bir yol dinlenir; her değişiklik
# "degisti(yol, veri)" sinyaliyle gelir ("put": yolun yeni değeri, "patch": alt alanlar). Bağlantı koparsa yeniden bağlanır.
class_name Akis
extends Node

signal degisti(olay: String, yol: String, veri: Variant)
signal koptu

var _http := HTTPClient.new()
var _host := ""
var _yol := ""
var _tampon := ""
var _bagli := false
var _bekle := 0.0
var aktif := false

# url: https://<db>/<yol>.json?auth=<token>
func baslat(url: String):
	var u := url.trim_prefix("https://")
	_host = u.get_slice("/", 0)
	_yol = "/" + u.substr(_host.length() + 1)
	aktif = true; _bagli = false; _bekle = 0.0
	_baglan()

func durdur():
	aktif = false; _http.close()

func _baglan():
	_http.close(); _tampon = ""
	_http.connect_to_host(_host, 443, TLSOptions.client())

func _process(dt: float):
	if not aktif: return
	_http.poll()
	match _http.get_status():
		HTTPClient.STATUS_CONNECTED:
			if not _bagli:
				_http.request(HTTPClient.METHOD_GET, _yol, ["Accept: text/event-stream"])
				_bagli = true
		HTTPClient.STATUS_BODY:
			var parca := _http.read_response_body_chunk()
			if parca.size() > 0:
				_tampon += parca.get_string_from_utf8()
				_coz()
		HTTPClient.STATUS_DISCONNECTED, HTTPClient.STATUS_CONNECTION_ERROR, HTTPClient.STATUS_TLS_HANDSHAKE_ERROR, HTTPClient.STATUS_CANT_CONNECT, HTTPClient.STATUS_CANT_RESOLVE:
			_bekle += dt
			if _bekle > 1.5:
				_bekle = 0.0; _bagli = false; koptu.emit(); _baglan()

func _coz():
	while _tampon.contains("\n\n"):
		var i := _tampon.find("\n\n")
		var blok := _tampon.substr(0, i); _tampon = _tampon.substr(i + 2)
		var olay := ""; var veri := ""
		for satir in blok.split("\n"):
			if satir.begins_with("event:"): olay = satir.substr(6).strip_edges()
			elif satir.begins_with("data:"): veri += satir.substr(5).strip_edges()
		if olay == "put" or olay == "patch":
			var j = JSON.parse_string(veri)
			if j is Dictionary: degisti.emit(olay, str(j.get("path", "/")), j.get("data"))
		elif olay == "auth_revoked" or olay == "cancel":
			_bagli = false; _baglan()
