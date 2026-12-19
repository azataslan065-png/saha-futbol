// SAHA FUTBOL telefon bildirimleri (2026-12-20): Firebase Cloud Messaging.
// Godot Android eklentisi (v2): oyun açılınca bildirim izni ister (Android 13+), "hepsi" konusuna abone olur,
// cihaz jetonunu oyuna "jeton" sinyaliyle verir. Bildirimler oyun kapalıyken sistem tarafından, açıkken
// SahaMesajServisi tarafından gösterilir. Firebase değerleri derlemede res/values/firebase_degerler.xml'e yazılır.
package com.azat.saha;

import android.Manifest;
import android.app.Activity;
import android.content.pm.PackageManager;
import android.os.Build;
import android.util.ArraySet;
import java.util.Set;
import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.SignalInfo;
import org.godotengine.godot.plugin.UsedByGodot;
import com.google.firebase.FirebaseApp;
import com.google.firebase.messaging.FirebaseMessaging;

public class SahaBildirim extends GodotPlugin {
	public SahaBildirim(Godot godot) { super(godot); }

	@Override public String getPluginName() { return "SahaBildirim"; }

	@Override public Set<SignalInfo> getPluginSignals() {
		Set<SignalInfo> s = new ArraySet<>();
		s.add(new SignalInfo("jeton", String.class));
		s.add(new SignalInfo("hata", String.class));
		return s;
	}

	@UsedByGodot
	public boolean hazir() {
		Activity a = getActivity();
		return a != null && !FirebaseApp.getApps(a).isEmpty();
	}

	@UsedByGodot
	public void baslat(String konu) {
		Activity a = getActivity();
		if (a == null) return;
		a.runOnUiThread(() -> {
			try {
				SahaMesajServisi.kanalKur(a);
				if (Build.VERSION.SDK_INT >= 33 && a.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED)
					a.requestPermissions(new String[]{Manifest.permission.POST_NOTIFICATIONS}, 7311);
				if (FirebaseApp.getApps(a).isEmpty()) { emitSignal("hata", "firebase yok"); return; }
				FirebaseMessaging m = FirebaseMessaging.getInstance();
				m.setAutoInitEnabled(true);
				if (konu != null && !konu.isEmpty()) m.subscribeToTopic(konu);
				m.getToken().addOnCompleteListener(t -> {
					if (t.isSuccessful() && t.getResult() != null) emitSignal("jeton", t.getResult());
					else emitSignal("hata", String.valueOf(t.getException()));
				});
			} catch (Throwable e) { emitSignal("hata", String.valueOf(e)); }
		});
	}

	@UsedByGodot
	public boolean izin_var() {
		Activity a = getActivity();
		if (a == null) return false;
		return Build.VERSION.SDK_INT < 33 || a.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED;
	}
}
