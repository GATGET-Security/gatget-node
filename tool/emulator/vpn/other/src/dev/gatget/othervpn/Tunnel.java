package dev.gatget.othervpn;

import android.content.Intent;
import android.net.VpnService;
import android.os.ParcelFileDescriptor;
import java.io.IOException;

/** Takes all traffic and loses it ("all"), or leads to one unused network ("some"). */
public final class Tunnel extends VpnService {
    private ParcelFileDescriptor tun;

    @Override
    public int onStartCommand(Intent intent, int flags, int id) {
        String mode = intent == null ? "off" : intent.getStringExtra("mode");
        close();
        if ("off".equals(mode)) {
            stopSelf();
            return START_NOT_STICKY;
        }
        Builder b = new Builder().setSession("Other VPN").addAddress("10.99.0.2", 32).addRoute("10.99.0.0", 24);
        if ("all".equals(mode)) b.addAddress("fd99::2", 128).addRoute("0.0.0.0", 0).addRoute("::", 0);
        tun = b.establish();
        return START_NOT_STICKY;
    }

    private void close() {
        try {
            if (tun != null) tun.close();
        } catch (IOException ignored) {
            // Gone already.
        }
        tun = null;
    }

    @Override
    public void onRevoke() {
        close();
        stopSelf();
    }
}
