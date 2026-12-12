# Dizilişler (istem §6.3): 4-4-2, 5-3-2, 4-3-3, 4-2-3-1, 4-3-2-1. Kendi kalesi x = -52,5 olan takım için (hücum +x).
# Sıra: 0 kaleci · 1–4/5 savunma · orta saha · forvetler (son iki eleman en öndekiler).
class_name Dizilis
extends RefCounted

const LISTE := {
	"4-4-2": [Vector3(-50, 0, 0), Vector3(-36, 0, -20), Vector3(-38, 0, -7), Vector3(-38, 0, 7), Vector3(-36, 0, 20),
		Vector3(-20, 0, -22), Vector3(-22, 0, -7), Vector3(-22, 0, 7), Vector3(-20, 0, 22), Vector3(-6, 0, -6), Vector3(-6, 0, 6)],
	"5-3-2": [Vector3(-50, 0, 0), Vector3(-34, 0, -24), Vector3(-39, 0, -11), Vector3(-40, 0, 0), Vector3(-39, 0, 11), Vector3(-34, 0, 24),
		Vector3(-22, 0, -12), Vector3(-24, 0, 0), Vector3(-22, 0, 12), Vector3(-6, 0, -6), Vector3(-6, 0, 6)],
	"4-3-3": [Vector3(-50, 0, 0), Vector3(-36, 0, -20), Vector3(-38, 0, -7), Vector3(-38, 0, 7), Vector3(-36, 0, 20),
		Vector3(-22, 0, -11), Vector3(-25, 0, 0), Vector3(-22, 0, 11), Vector3(-8, 0, -20), Vector3(-5, 0, 0), Vector3(-8, 0, 20)],
	"4-2-3-1": [Vector3(-50, 0, 0), Vector3(-36, 0, -20), Vector3(-38, 0, -7), Vector3(-38, 0, 7), Vector3(-36, 0, 20),
		Vector3(-26, 0, -7), Vector3(-26, 0, 7), Vector3(-14, 0, -18), Vector3(-13, 0, 0), Vector3(-14, 0, 18), Vector3(-4, 0, 0)],
	"4-3-2-1": [Vector3(-50, 0, 0), Vector3(-36, 0, -20), Vector3(-38, 0, -7), Vector3(-38, 0, 7), Vector3(-36, 0, 20),
		Vector3(-24, 0, -12), Vector3(-26, 0, 0), Vector3(-24, 0, 12), Vector3(-12, 0, -8), Vector3(-12, 0, 8), Vector3(-4, 0, 0)],
}
