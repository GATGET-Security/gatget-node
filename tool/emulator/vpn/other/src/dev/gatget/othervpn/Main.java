package dev.gatget.othervpn;

import android.app.Activity;
import android.content.Intent;
import android.net.VpnService;
import android.os.Bundle;
import android.util.Log;

/** The VPN app of somebody else, for the tests of tool/emulator/vpn. */
public final class Main extends Activity {
    @Override
    protected void onCreate(Bundle state) {
        super.onCreate(state);
        String mode = getIntent().getStringExtra("mode");
        // The test has allowed this VPN before.
        if (!"off".equals(mode) && VpnService.prepare(this) != null) Log.e("OtherVpn", "not allowed");
        startService(new Intent(this, Tunnel.class).putExtra("mode", mode));
        finish();
    }
}
