import java.io.*;
import java.nio.charset.StandardCharsets;
import java.nio.file.*;
import java.util.*;
import java.util.regex.*;
import java.util.zip.*;

/** Java 21 source launcher: no Python or system package repair required. */
class ClassroomFiles {
    static final LinkOption NOFOLLOW = LinkOption.NOFOLLOW_LINKS;
    static final long ZIP_LIMIT = 140L * 1024 * 1024;
    public static void main(String[] args) {
        try {
            if (args.length != 4) throw new IOException("Expected mode and three arguments");
            switch (args[0]) {
                case "tuff" -> tuff(Path.of(args[1]), args[2], args[3]);
                case "floor" -> floor(Path.of(args[1]), args[2], args[3]);
                default -> throw new IOException("Unknown installer mode");
            }
        } catch (Exception ex) {
            System.err.println("Classroom setup: " + ex.getMessage());
            System.exit(1);
        }
    }
    static boolean exists(Path p) { return Files.exists(p, NOFOLLOW); }
    static List<Path> tree(Path root) throws IOException {
        if (!Files.isDirectory(root, NOFOLLOW)) throw new IOException("Unexpected or linked directory: " + root);
        try (var stream = Files.walk(root)) {
            List<Path> entries = stream.sorted().toList();
            for (Path p : entries) {
                if (Files.isSymbolicLink(p) || (!Files.isDirectory(p, NOFOLLOW) && !Files.isRegularFile(p, NOFOLLOW)))
                    throw new IOException("Refusing unexpected or linked entry: " + p);
            }
            return entries;
        }
    }
    static Map<Path, Path> regularFiles(Path root) throws IOException {
        Map<Path,Path> files = new HashMap<>();
        for (Path p : tree(root)) if (Files.isRegularFile(p, NOFOLLOW)) files.put(root.relativize(p), p);
        return files;
    }
    static boolean identical(Path a, Path b) throws IOException {
        var left = regularFiles(a);
        var right = regularFiles(b);
        if (!left.keySet().equals(right.keySet())) return false;
        for (Path p : left.keySet()) if (Files.mismatch(left.get(p), right.get(p)) != -1) return false;
        return true;
    }
    static void copyTree(Path from, Path to) throws IOException {
        for (Path p : tree(from)) {
            Path dest = to.resolve(from.relativize(p));
            if (Files.isDirectory(p, NOFOLLOW)) Files.createDirectories(dest);
            else Files.copy(p, dest);
        }
    }
    static void deleteTree(Path root) throws IOException {
        if (!exists(root)) return;
        List<Path> paths = new ArrayList<>(tree(root));
        paths.sort(Comparator.reverseOrder());
        for (Path p : paths) Files.delete(p);
    }
    static void floor(Path root, String mode, String version) throws IOException {
        if (!mode.equals("0") && !mode.equals("1")) throw new IOException("Invalid floor mode");
        boolean enabled = mode.equals("1");
        Path source = root.resolve("classroom/datapacks/tigercraft-legacy-floor");
        Path target = root.resolve("server/world/datapacks/tigercraft-legacy-floor");
        Path config = root.resolve("server/plugins/ViaBackwards/config.yml");
        Path jar = root.resolve("server/plugins/ViaBackwards-" + version + ".jar");
        tree(source);
        if (exists(target) && !identical(source, target))
            throw new IOException("Legacy floor pack differs from managed copy; preserving " + target);
        if (exists(target.resolveSibling("tigercraft-legacy-floor.zip")))
            throw new IOException("Conflicting legacy floor ZIP pack; preserving it");
        if (exists(config) && !Files.isRegularFile(config, NOFOLLOW))
            throw new IOException("Refusing to replace unexpected or symlinked ViaBackwards config");
        String original;
        if (exists(config)) original = Files.readString(config);
        else try (ZipFile zip = new ZipFile(jar.toFile())) {
            ZipEntry entry = zip.getEntry("assets/viabackwards/config.yml");
            if (entry == null) throw new IOException("ViaBackwards JAR is missing default config");
            try (InputStream input = zip.getInputStream(entry)) {
                original = new String(input.readAllBytes(), StandardCharsets.UTF_8);
            }
        }
        Matcher key = Pattern.compile("(?m)^bedrock-at-y-0:[^\\r\\n]*").matcher(original);
        if (!key.find()) throw new IOException("Expected one top-level bedrock-at-y-0 setting; preserving config");
        int start = key.start(), end = key.end();
        String line = key.group();
        if (key.find() || !line.matches("bedrock-at-y-0:[ \\t]*(true|false)[ \\t]*(?:#.*)?"))
            throw new IOException("Unexpected or duplicate ViaBackwards floor value; preserving config");
        String updated = original.substring(0, start) +
            line.replaceFirst("(?<=:)[ \\t]*(?:true|false)", " " + enabled) + original.substring(end);
        if (!exists(config) || !original.equals(updated)) {
            Files.createDirectories(config.getParent());
            boolean hadConfig = exists(config);
            Path backup = config.resolveSibling("config.yml.before-legacy-floor");
            if (hadConfig && !exists(backup)) Files.copy(config, backup, StandardCopyOption.COPY_ATTRIBUTES);
            Path temp = Files.createTempFile(config.getParent(), ".floor-", ".tmp");
            try {
                Files.writeString(temp, updated);
                if (hadConfig && Files.getFileStore(config).supportsFileAttributeView("posix"))
                    Files.setPosixFilePermissions(temp, Files.getPosixFilePermissions(config));
                Files.move(temp, config, StandardCopyOption.ATOMIC_MOVE, StandardCopyOption.REPLACE_EXISTING);
            } finally { Files.deleteIfExists(temp); }
        }
        if (enabled && !exists(target)) {
            Files.createDirectories(target.getParent());
            Path work = Files.createTempDirectory(target.getParent(), ".legacy-floor-");
            try {
                Path staged = work.resolve("pack");
                copyTree(source, staged);
                Files.move(staged, target, StandardCopyOption.ATOMIC_MOVE);
            } finally { deleteTree(work); }
        } else if (!enabled && exists(target)) {
            deleteTree(target);
        }
        System.out.println("Legacy floor: " + (enabled ? "ON (virtual Y=0 bedrock + Overworld rescue guard)" : "OFF (full-depth testing)"));
        if (enabled) System.out.println("After Paper starts, confirm file/tigercraft-legacy-floor in: datapack list enabled");
    }
    static void tuff(Path work, String version, String blob) throws IOException {
        Path extracted = Files.createDirectory(work.resolve("extracted"));
        long total = 0;
        Set<Path> seen = new HashSet<>();
        try (ZipFile zip = new ZipFile(work.resolve("tuff.zip").toFile())) {
            var entries = zip.entries();
            while (entries.hasMoreElements()) {
                ZipEntry entry = entries.nextElement();
                String name = entry.getName();
                if (name.isBlank() || name.contains("\\") || name.startsWith("/") || name.contains(":"))
                    throw new IOException("Unsafe ZIP entry: " + name);
                Path relative = Path.of(name);
                for (Path part : relative) if (part.toString().equals("..")) throw new IOException("Unsafe ZIP entry: " + name);
                Path dest = extracted.resolve(relative).normalize();
                if (!dest.startsWith(extracted) || dest.equals(extracted) || !seen.add(dest))
                    throw new IOException("Unsafe or duplicate ZIP entry: " + name);
                if (entry.isDirectory()) {
                    Files.createDirectories(dest);
                    continue;
                }
                if (entry.getSize() > ZIP_LIMIT - total) throw new IOException("TuffClient archive expands beyond 140 MB");
                Files.createDirectories(dest.getParent());
                // Archive entries are only ever written as regular files, never symlinks.
                try (InputStream in = zip.getInputStream(entry);
                     OutputStream out = Files.newOutputStream(dest, StandardOpenOption.CREATE_NEW)) {
                    byte[] buffer = new byte[65536];
                    for (int n; (n = in.read(buffer)) != -1;) {
                        total += n;
                        if (total > ZIP_LIMIT) throw new IOException("TuffClient archive expands beyond 140 MB");
                        out.write(buffer, 0, n);
                    }
                }
            }
        }
        List<Path> roots;
        try (var paths = Files.walk(extracted)) {
            roots = paths.filter(p -> p.getFileName().toString().equals("classes.js") && Files.isRegularFile(p, NOFOLLOW))
                .map(Path::getParent)
                .filter(p -> Files.isRegularFile(p.resolve("index.html"), NOFOLLOW) && Files.isRegularFile(p.resolve("assets.epk"), NOFOLLOW))
                .toList();
        }
        if (roots.size() != 1) throw new IOException("Expected one JS client root in archive");
        Path dest = work.resolve("client");
        Files.move(roots.getFirst(), dest);
        Path index = dest.resolve("index.html");
        String html = Files.readString(index);
        if (html.startsWith("\uFEFF")) html = html.substring(1);
        Matcher head = Pattern.compile("<head\\b[^>]*>", Pattern.CASE_INSENSITIVE).matcher(html);
        if (!head.find()) throw new IOException("TuffClient upstream HTML has no <head> tag");
        String bootstrap = """
<script>
(function () {
  var currentOptions = window.eaglercraftXOpts;
  var endpoint = window.location.origin.replace(/^http/, "ws");
  function addClassroomServer(options) {
    if (!options || typeof options !== "object") return;
    var servers = Array.isArray(options.servers) ? options.servers : [];
    if (!servers.some(function(s) { return s && s.addr === endpoint; })) {
      servers.unshift({addr: endpoint, name: "TigerCraft (full-depth mining)"});
    }
    options.servers = servers;
  }
  addClassroomServer(currentOptions);
  try {
    Object.defineProperty(window, "eaglercraftXOpts", {
      configurable: true,
      enumerable: true,
      get: function() { return currentOptions; },
      set: function(value) {
        currentOptions = value;
        addClassroomServer(value);
      }
    });
  } catch (e) {
    // Retain upstream client behavior if the launcher has a locked option.
  }
})();
</script>
            """;
        Files.writeString(index, html.substring(0, head.end()) + bootstrap + html.substring(head.end()));
        Files.writeString(dest.resolve("tigercraft-ready.txt"), version + " " + blob + "\n");
    }
}
