import java.io.BufferedReader;
import java.io.InputStreamReader;
import java.net.HttpURLConnection;
import java.net.URL;

float latest_vercode = -1;


float check_if_newer_ver() {
    if (latest_vercode != -1) return latest_vercode - VERCODE;
    JSONObject latest = null;
    
    try {
        URL url = new URL("https://api.github.com/repos/vlcoo/P3synth/releases/latest");
        HttpURLConnection connection = (HttpURLConnection) url.openConnection();
        connection.setRequestMethod("GET");
        connection.setConnectTimeout(5000);
        connection.setReadTimeout(5000);
        connection.setRequestProperty("Accept", "application/json");
        
        if (connection.getResponseCode() != 200) {
            connection.disconnect();
            return 0;
        }
        
        BufferedReader in = new BufferedReader(new InputStreamReader(connection.getInputStream()));
        String inputLine;
        StringBuilder content = new StringBuilder();
        while ((inputLine = in.readLine()) != null) {
            content.append(inputLine);
        }
        in.close();
        latest = parseJSONObject(content.toString());
        
        connection.disconnect();
        
    } catch (Exception e) {
        return 0;
    }
    
    if (latest == null) return -1000;
    latest_vercode = Float.parseFloat(latest.getString("name").replace("v", ""));
    return latest_vercode - VERCODE;
}
