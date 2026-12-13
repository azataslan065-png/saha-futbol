# Ses dosyasını baytlarından tanıyıp yükler (uzantıya güvenmez): WAV, MP3, OGG Vorbis. Çalınamayan biçimlerde (webm/Opus,
# mp4/AAC) null döner. Hem Ses (panel efektleri) hem Anlatim (Ses Kaydı kayıtları) kullanır.
class_name SesCozucu
extends RefCounted

static func bayttan(b: PackedByteArray) -> AudioStream:
	if b.size() < 64: return null
	var bas := b.slice(0, 4).get_string_from_ascii()
	if bas == "RIFF": return AudioStreamWAV.load_from_buffer(b)
	if bas == "OggS": return AudioStreamOggVorbis.load_from_buffer(b)      # Opus içeren ogg çözülemez → null
	if bas.begins_with("ID3") or (b[0] == 0xFF and (b[1] & 0xE0) == 0xE0): return AudioStreamMP3.load_from_buffer(b)
	return null

static func dosyadan(yol: String) -> AudioStream:
	if not FileAccess.file_exists(yol): return null
	return bayttan(FileAccess.get_file_as_bytes(yol))
