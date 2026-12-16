import java.awt.Desktop;
import java.io.IOException;
import java.net.URI;
import java.net.URISyntaxException;
import java.time.LocalDate;
import java.net.http.*;
import java.net.http.HttpResponse.BodyHandlers;

float latest_vercode = -1;
HttpClient updateClient;
URI updateCheckUri = URI.create("https://api.github.com/repos/vlcoo/P3synth/releases/latest");


float check_if_newer_ver() {
    if (latest_vercode != -1) return latest_vercode - VERCODE;
    if (updateClient == null) updateClient = HttpClient.newHttpClient();
    HttpRequest request = HttpRequest.newBuilder()
        .uri(updateCheckUri)
        .GET()
        .build();
    
    JSONObject latest;
    try { 
        HttpResponse<String> r = updateClient.send(request, BodyHandlers.ofString()); 
        if (r.statusCode() != 200) return 0;
        latest = parseJSONObject(r.body());
    }
    catch (NullPointerException npe) { return 0; }
    catch (RuntimeException re) { return 0; }
    catch (IOException ioe) { return 0; }
    catch (InterruptedException ie) { return 0; }
    
    if (latest == null) return -1000;
    latest_vercode = Float.parseFloat(latest.getString("name").replace("v", ""));
    return latest_vercode - VERCODE;
}


void download_latest_ver() {
    open_web_url("https://github.com/vlcoo/P3synth/releases/latest/download/P3synth.jar");
}


void open_web_url(String url) {
    Desktop desktop = java.awt.Desktop.getDesktop();
    try {
        desktop.browse(new URI(url));
    }
    catch (URISyntaxException use) {}
    catch (IOException ioe) {}
}
