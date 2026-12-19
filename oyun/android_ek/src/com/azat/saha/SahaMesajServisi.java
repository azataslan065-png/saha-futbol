// Oyun açıkken gelen bildirimi de gösterir (FCM bunu kendisi göstermez); kanal: "genel".
package com.azat.saha;

import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.content.Context;
import android.content.Intent;
import android.os.Build;
import com.google.firebase.messaging.FirebaseMessagingService;
import com.google.firebase.messaging.RemoteMessage;

public class SahaMesajServisi extends FirebaseMessagingService {
	static final String KANAL = "genel";

	static void kanalKur(Context c) {
		if (Build.VERSION.SDK_INT < 26) return;
		NotificationManager nm = (NotificationManager) c.getSystemService(Context.NOTIFICATION_SERVICE);
		if (nm != null && nm.getNotificationChannel(KANAL) == null)
			nm.createNotificationChannel(new NotificationChannel(KANAL, "Duyurular", NotificationManager.IMPORTANCE_HIGH));
	}

	@Override public void onMessageReceived(RemoteMessage r) {
		String baslik = null, metin = null;
		if (r.getNotification() != null) { baslik = r.getNotification().getTitle(); metin = r.getNotification().getBody(); }
		if (baslik == null) baslik = r.getData().get("baslik");
		if (metin == null) metin = r.getData().get("metin");
		if (baslik == null && metin == null) return;
		kanalKur(this);
		Intent ac = getPackageManager().getLaunchIntentForPackage(getPackageName());
		PendingIntent pi = ac == null ? null : PendingIntent.getActivity(this, 0, ac, PendingIntent.FLAG_IMMUTABLE | PendingIntent.FLAG_UPDATE_CURRENT);
		Notification.Builder b = Build.VERSION.SDK_INT >= 26 ? new Notification.Builder(this, KANAL) : new Notification.Builder(this);
		b.setSmallIcon(getApplicationInfo().icon).setContentTitle(baslik).setContentText(metin)
			.setStyle(new Notification.BigTextStyle().bigText(metin)).setAutoCancel(true);
		if (pi != null) b.setContentIntent(pi);
		NotificationManager nm = (NotificationManager) getSystemService(Context.NOTIFICATION_SERVICE);
		if (nm != null) nm.notify((int) (System.currentTimeMillis() & 0xfffffff), b.build());
	}

	@Override public void onNewToken(String t) { }
}
