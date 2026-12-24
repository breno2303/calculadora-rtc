import com.sun.net.httpserver.*;
import java.io.*;
import java.net.*;
import java.net.http.*;
import java.nio.file.*;
import java.security.MessageDigest;
import java.time.Duration;
import java.util.*;

/** Sobe as APIs, serve o front-end e faz proxy. Uso: java Launcher.java  (ou o .exe gerado pelo jpackage). */
public class Launcher {
    static final List<Process> filhos = new ArrayList<>();
    static final Map<String, Process> nomeados = new LinkedHashMap<>();
    static final Map<String, Path> logsFilhos = new HashMap<>();
    static final Map<String, String> rotas = new LinkedHashMap<>();
    static Path raiz, logs;
    static volatile String status = "Iniciando serviços…";
    static volatile String atualizacao = "{\"nova\":false}";
    static volatile String integridade = "{\"ok\":true,\"verificado\":false}";
    static final boolean SEM_JANELA = System.getenv("CALCRTC_HEADLESS") != null;

    public static void main(String[] a) {
        try {
            if (a.length >= 2 && a[0].equals("gerar-integridade")) { principal(a); return; }
            Path dir = Path.of(System.getProperty("user.home"), ".calculadora-rtc", "logs");
            Files.createDirectories(dir);
            var ps = new PrintStream(new FileOutputStream(dir.resolve("launcher.log").toFile(), true), true, "UTF-8");
            System.setOut(ps); System.setErr(ps);                       // o aplicativo instalado nao tem console: registra tudo em arquivo
            System.out.println("=== " + java.time.LocalDateTime.now() + " | Java " + System.getProperty("java.version") + " | " + System.getProperty("os.name") + " " + System.getProperty("os.arch"));
        } catch (Exception e) { /* segue sem arquivo de registro */ }
        try { principal(a); }
        catch (Throwable t) {
            t.printStackTrace();
            String msg = "Nao foi possivel iniciar a Calculadora da Reforma Tributaria.\n" + t + "\nVeja o arquivo launcher.log em " + Path.of(System.getProperty("user.home"), ".calculadora-rtc", "logs");
            System.out.println(msg);
            if (!SEM_JANELA && !java.awt.GraphicsEnvironment.isHeadless()) { try { javax.swing.JOptionPane.showMessageDialog(null, msg, "Calculadora RTC", javax.swing.JOptionPane.ERROR_MESSAGE); } catch (Throwable ignorada) { } }
            System.exit(1);
        }
    }

    static void principal(String[] a) throws Exception {
        if (a.length >= 2 && a[0].equals("gerar-integridade")) { gerarIntegridade(Path.of(a[1]).toAbsolutePath()); return; }
        raiz = Path.of(System.getProperty("app.home", "")).toAbsolutePath();
        logs = Path.of(System.getProperty("user.home"), ".calculadora-rtc", "logs");
        Files.createDirectories(logs);
        HttpClient http = HttpClient.newHttpClient();

        HttpServer srv = null; int porta = 0;
        for (int p = 9000; p <= 9010 && srv == null; p++) {
            if (jaRodando(http, p)) { abrir(p); return; }          // instância única: só abre o navegador
            try { srv = HttpServer.create(new InetSocketAddress("127.0.0.1", p), 0); porta = p; } catch (IOException e) { }
        }
        if (srv == null) { System.err.println("Nenhuma porta livre entre 9000 e 9010."); return; }

        String problemas = verificaIntegridade();
        if (!problemas.isEmpty()) {
            integridade = "{\"ok\":false,\"verificado\":true,\"detalhe\":\"" + problemas.replace("\\", "/").replace("\"", "'") + "\"}";
            status = "Arquivos modificados ou corrompidos: reinstale o aplicativo.";
            System.out.println("[INTEGRIDADE] " + problemas);
        }
        boolean integro = problemas.isEmpty();
        String javaBin = Path.of(System.getProperty("java.home"), "bin", "java").toString();
        int pr = integro ? subir("Regime Geral", "bin/api-regime-geral.jar", javaBin) : 0;
        int ps = integro ? subir("Simples Nacional", "bin/api-simples-nacional.jar", javaBin) : 0;
        if (pr > 0) rotas.put("/api/regime/", "http://127.0.0.1:" + pr + "/api/");
        if (ps > 0) rotas.put("/api/simples/", "http://127.0.0.1:" + ps + "/api/");
        String exe = System.getProperty("os.name").toLowerCase().contains("win") ? "bin/danfse-service.exe" : "bin/danfse-service";
        int pd = integro ? subir("DANFSe", exe, null) : 0;
        if (pd > 0) rotas.put("/api/danfse", "http://127.0.0.1:" + pd + "/api/danfse");

        Runtime.getRuntime().addShutdownHook(new Thread(() -> filhos.forEach(Process::destroyForcibly)));
        final int porta0 = porta;
        srv.createContext("/", ex -> {
            String p = ex.getRequestURI().getPath();
            String host = ex.getRequestHeaders().getFirst("Host"), origem = ex.getRequestHeaders().getFirst("Origin");
            if (host == null || !host.matches("(localhost|127\\.0\\.0\\.1):\\d+") || (origem != null && !origem.matches("http://(localhost|127\\.0\\.0\\.1):\\d+"))) { json(ex, 403, "{}"); return; }  // bloqueia DNS rebinding e sites externos
            ex.getResponseHeaders().add("X-Calculadora-RTC", "1");
            ex.getResponseHeaders().add("X-Content-Type-Options", "nosniff");
            ex.getResponseHeaders().add("X-Frame-Options", "DENY");
            ex.getResponseHeaders().add("Referrer-Policy", "no-referrer");
            ex.getResponseHeaders().add("Content-Security-Policy", "frame-ancestors 'none'; base-uri 'none'; object-src 'none'; form-action 'self'; connect-src 'self'");
            if (p.equals("/integridade")) { json(ex, 200, integridade); return; }
            if (p.equals("/saude")) { json(ex, 200, saude()); return; }
            for (var r : rotas.entrySet())
                if (p.startsWith(r.getKey())) { proxy(http, ex, r.getKey().endsWith("/") ? r.getValue() + p.substring(r.getKey().length()) : r.getValue()); return; }
            if (p.equals("/atualizacao")) { json(ex, 200, atualizacao); return; }
            if (p.startsWith("/dados/")) { dados(ex, p.substring(7)); return; }
            if (p.startsWith("/config/")) { ex.getResponseHeaders().add("Cache-Control", "no-store"); estatico(ex, raiz.resolve("config"), p.substring(7)); }
            else estatico(ex, raiz.resolve("web"), p);
        });
        srv.start();
        System.out.println("Servidor em http://localhost:" + porta0);

        new Thread(() -> {
            long fim = System.currentTimeMillis() + 180_000;
            String hoje = java.time.LocalDate.now().toString(), r = "http://127.0.0.1:" + pr + "/api/calculadora/";
            while (pr > 0 && !ok(http, r + "dados-abertos/ufs") && System.currentTimeMillis() < fim) dormir(700);
            while (ps > 0 && !aberta(ps) && System.currentTimeMillis() < fim) dormir(500);
            status = "Em execução — http://localhost:" + porta0;
            System.out.println(status); abrir(porta0);
            // aquecimento: primeiras consultas ao banco e ao JIT, antes do usuário digitar
            if (pr > 0) { ok(http, r + "dados-abertos/ncm/vigentes?data=" + hoje); ok(http, r + "dados-abertos/classificacoes-tributarias/cbs-ibs?data=" + hoje); }
            if (ps > 0) ok(http, "http://127.0.0.1:" + ps + "/api/calculadora/simples-nacional/atividades?data=" + hoje + "&tpDoc=91");
        }).start();
        new Thread(() -> verificaAtualizacao(http)).start();
        janela(porta0);
    }

    static int subir(String nome, String arq, String javaBin) throws IOException {
        Path alvo = raiz.resolve(arq);
        if (!Files.exists(alvo)) { System.out.println("[aviso] " + nome + ": " + arq + " não encontrado — ignorando."); return 0; }
        int porta = livre();
        List<String> cmd = javaBin != null ? List.of(javaBin, "-XX:TieredStopAtLevel=1", "-XX:+UseSerialGC", "-Dspring.jmx.enabled=false", "-Dspring.profiles.active=offline", "-jar", alvo.toString()) : List.of(alvo.toString());
        var pb = new ProcessBuilder(cmd).directory(raiz.toFile()).redirectErrorStream(true)
            .redirectOutput(logs.resolve(nome.replace(' ', '-').toLowerCase() + ".log").toFile());
        pb.environment().put("SERVER_PORT", String.valueOf(porta));
        pb.environment().put("SERVER_ADDRESS", "127.0.0.1");
        pb.environment().put("MANAGEMENT_SERVER_ADDRESS", "127.0.0.1");
        pb.environment().put("MANAGEMENT_SERVER_PORT", String.valueOf(livre()));
        Process proc = pb.start();
        filhos.add(proc); nomeados.put(nome, proc); logsFilhos.put(nome, logs.resolve(nome.replace(' ', '-').toLowerCase() + ".log"));
        System.out.println("[ok] " + nome + " na porta " + porta);
        return porta;
    }

    static int livre() throws IOException { try (var s = new ServerSocket(0)) { return s.getLocalPort(); } }
    static boolean aberta(int p) { try (var s = new Socket()) { s.connect(new InetSocketAddress("127.0.0.1", p), 300); return true; } catch (IOException e) { return false; } }
    static boolean ok(HttpClient h, String u) {
        try { return h.send(HttpRequest.newBuilder(URI.create(u)).timeout(Duration.ofSeconds(30)).build(), HttpResponse.BodyHandlers.discarding()).statusCode() == 200; }
        catch (Exception e) { return false; }
    }
    static void dormir(long ms) { try { Thread.sleep(ms); } catch (InterruptedException e) { } }

    static boolean jaRodando(HttpClient http, int p) {
        try {
            var r = http.send(HttpRequest.newBuilder(URI.create("http://127.0.0.1:" + p + "/")).timeout(Duration.ofMillis(800)).build(), HttpResponse.BodyHandlers.discarding());
            return r.headers().firstValue("X-Calculadora-RTC").isPresent();
        } catch (Exception e) { return false; }
    }

    static void abrir(int p) {
        String url = "http://localhost:" + p;
        if (SEM_JANELA) { System.out.println("Abra no navegador: " + url); return; }
        try { if (java.awt.Desktop.isDesktopSupported()) { java.awt.Desktop.getDesktop().browse(URI.create(url)); return; } } catch (Exception e) { }
        System.out.println("Abra no navegador: " + url);
    }

    static void janela(int porta) throws Exception {
        if (SEM_JANELA || java.awt.GraphicsEnvironment.isHeadless()) return;
        javax.swing.SwingUtilities.invokeLater(() -> {
            var f = new javax.swing.JFrame("Calculadora da Reforma Tributária");
            var lbl = new javax.swing.JLabel(status);
            var btAbrir = new javax.swing.JButton("Abrir no navegador");
            var sair = new javax.swing.JButton("Encerrar");
            btAbrir.addActionListener(e -> abrir(porta));
            sair.addActionListener(e -> System.exit(0));
            var painel = new javax.swing.JPanel(new java.awt.GridLayout(3, 1, 8, 8));
            painel.setBorder(javax.swing.BorderFactory.createEmptyBorder(14, 18, 14, 18));
            painel.add(lbl); painel.add(btAbrir); painel.add(sair);
            f.add(painel);
            f.setDefaultCloseOperation(javax.swing.WindowConstants.DO_NOTHING_ON_CLOSE);
            f.addWindowListener(new java.awt.event.WindowAdapter() { public void windowClosing(java.awt.event.WindowEvent e) { f.setState(java.awt.Frame.ICONIFIED); } });
            f.pack(); f.setLocationByPlatform(true); f.setVisible(true);
            new javax.swing.Timer(1000, e -> lbl.setText(status)).start();
        });
    }

    /** Integridade: integridade.sha256 lista o SHA-256 de bin\\, web\\ e launcher.jar, gerado no empacotamento. Detecta corrupção e adulteração simples. */
    static List<Path> protegidos(Path r) throws IOException {
        List<Path> l = new ArrayList<>();
        for (String s : new String[]{"bin", "web", "launcher.jar"}) {
            Path q = r.resolve(s);
            if (Files.isDirectory(q)) { try (var w = Files.walk(q)) { w.filter(Files::isRegularFile).forEach(l::add); } }
            else if (Files.isRegularFile(q)) l.add(q);
        }
        l.sort(Comparator.comparing(Path::toString)); return l;
    }
    static String sha256(Path f) throws Exception {
        var md = MessageDigest.getInstance("SHA-256");
        try (var in = Files.newInputStream(f)) { byte[] b = new byte[1 << 16]; int n; while ((n = in.read(b)) > 0) md.update(b, 0, n); }
        return HexFormat.of().formatHex(md.digest());
    }
    static void gerarIntegridade(Path r) throws Exception {
        StringBuilder sb = new StringBuilder();
        for (Path f : protegidos(r)) sb.append(sha256(f)).append("  ").append(r.relativize(f).toString().replace('\\', '/')).append('\n');
        Files.writeString(r.resolve("integridade.sha256"), sb.toString());
        System.out.println("integridade.sha256 gerado com " + sb.toString().lines().count() + " arquivos.");
    }
    static String verificaIntegridade() {
        try {
            Path m = raiz.resolve("integridade.sha256");
            if (!Files.exists(m)) return "";                       // modo de desenvolvimento: sem manifesto
            Map<String, String> esperado = new HashMap<>();
            for (String l : Files.readAllLines(m)) { int i = l.indexOf("  "); if (i > 0) esperado.put(l.substring(i + 2), l.substring(0, i)); }
            List<String> ruins = new ArrayList<>(); Set<String> vistos = new HashSet<>();
            for (Path f : protegidos(raiz)) {
                String rel = raiz.relativize(f).toString().replace('\\', '/'); vistos.add(rel);
                String h = esperado.get(rel);
                if (h == null) ruins.add("arquivo inesperado: " + rel); else if (!h.equals(sha256(f))) ruins.add("arquivo modificado: " + rel);
            }
            for (String rel : esperado.keySet()) if (!vistos.contains(rel)) ruins.add("arquivo ausente: " + rel);
            if (ruins.isEmpty()) integridade = "{\"ok\":true,\"verificado\":true}";
            return String.join("; ", ruins);
        } catch (Exception e) { return "falha ao verificar a integridade: " + e.getMessage(); }
    }

    static String js(String s) {
        StringBuilder b = new StringBuilder();
        for (char c : s.toCharArray()) { if (c == '\\' || c == '"') b.append('\\').append(c); else if (c == '\n' || c == '\r' || c == '\t') b.append(' '); else if (c >= 32) b.append(c); }
        return b.toString();
    }
    static String final8(Path f) {
        try (var r = new RandomAccessFile(f.toFile(), "r")) {
            long n = Math.min(r.length(), 4000); r.seek(r.length() - n); byte[] b = new byte[(int) n]; r.readFully(b);
            String[] ls = new String(b, "UTF-8").split("\\R"); return String.join(" | ", Arrays.copyOfRange(ls, Math.max(0, ls.length - 8), ls.length));
        } catch (Exception e) { return ""; }
    }
    /** Estado dos processos filhos: permite mostrar na tela por que uma API nao subiu. */
    static String saude() {
        StringBuilder sb = new StringBuilder("{\"filhos\":[");
        boolean primeiro = true;
        for (var e : nomeados.entrySet()) {
            Process p = e.getValue(); boolean vivo = p.isAlive();
            if (!primeiro) sb.append(','); primeiro = false;
            sb.append("{\"nome\":\"").append(js(e.getKey())).append("\",\"vivo\":").append(vivo);
            if (!vivo) sb.append(",\"codigo\":").append(p.exitValue()).append(",\"ultimasLinhas\":\"").append(js(final8(logsFilhos.get(e.getKey())))).append('"');
            sb.append('}');
        }
        return sb.append("],\"logs\":\"").append(js(logs.toString())).append("\"}").toString();
    }

    static void json(HttpExchange ex, int code, String corpo) throws IOException {
        byte[] b = corpo.getBytes("UTF-8");
        ex.getResponseHeaders().add("Content-Type", "application/json; charset=utf-8");
        ex.sendResponseHeaders(code, b.length); ex.getResponseBody().write(b); ex.close();
    }

    /** Histórico e cenários salvos: um arquivo JSON por entrada em ~/.calculadora-rtc/dados (gravados só pela própria página). */
    static void dados(HttpExchange ex, String id) throws IOException {
        try {
            String org = ex.getRequestHeaders().getFirst("Origin");
            if (org != null && !org.matches("http://(localhost|127\\.0\\.0\\.1):\\d+")) { json(ex, 403, "{}"); return; }
            Path dir = Path.of(System.getProperty("user.home"), ".calculadora-rtc", "dados"); Files.createDirectories(dir);
            String m = ex.getRequestMethod();
            if (id.isEmpty() && m.equals("GET")) {
                List<Path> fs; try (var st = Files.list(dir)) { fs = st.filter(f -> f.toString().endsWith(".json")).sorted(Comparator.comparingLong((Path f) -> f.toFile().lastModified()).reversed()).toList(); }
                StringBuilder sb = new StringBuilder("["); boolean primeiro = true;
                for (Path f : fs) { if (!primeiro) sb.append(','); sb.append(Files.readString(f)); primeiro = false; }
                json(ex, 200, sb.append(']').toString()); return;
            }
            if (!id.matches("[A-Za-z0-9_-]{1,64}")) { json(ex, 400, "{}"); return; }
            Path f = dir.resolve(id + ".json");
            switch (m) {
                case "PUT" -> { Files.write(f, ex.getRequestBody().readNBytes(5_000_000)); json(ex, 200, "{\"ok\":true}"); }
                case "DELETE" -> { Files.deleteIfExists(f); json(ex, 200, "{\"ok\":true}"); }
                case "GET" -> { if (Files.exists(f)) json(ex, 200, Files.readString(f)); else json(ex, 404, "{}"); }
                default -> json(ex, 405, "{}");
            }
        } catch (Exception e) { try { json(ex, 500, "{\"erro\":\"falha ao acessar os dados\"}"); } catch (Exception ignorada) { } }
    }

    /** Lê config/atualizacao.json; se houver urlVersao, compara a versão publicada com a instalada e só avisa (não instala sozinho). */
    static String campo(String json, String k) {
        var m = java.util.regex.Pattern.compile("\"" + k + "\"\\s*:\\s*\"([^\"]*)\"").matcher(json);
        return m.find() ? m.group(1) : "";
    }
    static int num(String s) { try { return Integer.parseInt(s.replaceAll("\\D", "")); } catch (Exception e) { return 0; } }
    static boolean maisNova(String a, String b) {
        String[] x = a.split("\\."), y = b.split("\\.");
        for (int i = 0; i < Math.max(x.length, y.length); i++) { int p = i < x.length ? num(x[i]) : 0, q = i < y.length ? num(y[i]) : 0; if (p != q) return p > q; }
        return false;
    }
    static void verificaAtualizacao(HttpClient semUso) {
        try {
            HttpClient http = HttpClient.newBuilder().followRedirects(HttpClient.Redirect.NORMAL).build();
            String cfg = Files.readString(raiz.resolve("config").resolve("atualizacao.json"));
            String atual = campo(cfg, "versaoAtual"), url = campo(cfg, "urlVersao");
            atualizacao = "{\"nova\":false,\"atual\":\"" + atual + "\"}";
            if (url.isEmpty()) return;
            var r = http.send(HttpRequest.newBuilder(URI.create(url)).timeout(Duration.ofSeconds(6)).build(), HttpResponse.BodyHandlers.ofString());
            if (r.statusCode() != 200) return;
            String v = campo(r.body(), "versao");
            if (!v.isEmpty() && maisNova(v, atual))
                atualizacao = "{\"nova\":true,\"atual\":\"" + atual + "\",\"versao\":\"" + v + "\",\"url\":\"" + campo(r.body(), "url") + "\"}";
        } catch (Exception e) { }
    }

    static void proxy(HttpClient http, HttpExchange ex, String destino) throws IOException {
        try {
            String q = ex.getRequestURI().getRawQuery();
            var rb = HttpRequest.newBuilder(URI.create(destino + (q == null ? "" : "?" + q)))
                .method(ex.getRequestMethod(), HttpRequest.BodyPublishers.ofByteArray(ex.getRequestBody().readAllBytes()));
            for (String h : List.of("Content-Type", "Accept")) if (ex.getRequestHeaders().getFirst(h) != null) rb.header(h, ex.getRequestHeaders().getFirst(h));
            var resp = http.send(rb.build(), HttpResponse.BodyHandlers.ofByteArray());
            resp.headers().map().forEach((k, v) -> { if (k.equalsIgnoreCase("content-type") || k.toLowerCase().startsWith("x-warning")) ex.getResponseHeaders().add(k, v.get(0)); });
            if (ex.getRequestMethod().equals("GET") && ex.getRequestURI().getPath().contains("dados-abertos")) ex.getResponseHeaders().add("Cache-Control", "max-age=3600");
            ex.sendResponseHeaders(resp.statusCode(), resp.body().length == 0 ? -1 : resp.body().length);
            if (resp.body().length > 0) ex.getResponseBody().write(resp.body());
        } catch (Exception e) {
            byte[] msg = "{\"erro\":\"Serviço indisponível (ainda iniciando?)\"}".getBytes("UTF-8");
            ex.getResponseHeaders().add("Content-Type", "application/json");
            ex.sendResponseHeaders(502, msg.length); ex.getResponseBody().write(msg);
        } finally { ex.close(); }
    }

    static void estatico(HttpExchange ex, Path web, String p) throws IOException {
        Path f = web.resolve(p.equals("/") ? "index.html" : p.substring(1)).normalize();
        if (!f.startsWith(web) || !Files.isRegularFile(f)) { ex.sendResponseHeaders(404, -1); ex.close(); return; }
        String n = f.toString(); String tipo = n.endsWith(".html") ? "text/html; charset=utf-8" : n.endsWith(".js") ? "text/javascript" : n.endsWith(".json") ? "application/json; charset=utf-8" : n.endsWith(".wasm") ? "application/wasm" : "application/octet-stream";
        byte[] b = Files.readAllBytes(f);
        ex.getResponseHeaders().add("Content-Type", tipo); ex.sendResponseHeaders(200, b.length); ex.getResponseBody().write(b); ex.close();
    }
}
