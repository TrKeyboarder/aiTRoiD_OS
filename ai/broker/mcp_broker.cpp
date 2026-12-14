// aiTRoiD MCP broker (prototype): token-gated local tool server for the AI engine.
// Binds 127.0.0.1 only. Tools are dispatched through the policy tiers
// (see ai/POLICY.md): the broker never executes Tier 2/3 actions directly,
// it only reports the decision the PolicyEngine must enforce.
//
// Protocol (HTTP/JSON, deliberately tiny):
//   POST /mcp   Header: X-Aitroid-Token: <token>
//   {"method":"tools/list"}
//   {"method":"tools/call","params":{"name":"get_device_info"}}
//   {"method":"tools/call","params":{"name":"read_logs","path":"/data/local/tmp/x.log","lines":50}}
//   {"method":"tools/call","params":{"name":"policy_check","tier":2,"action":"set_power_profile"}}
// This host/guest prototype shares the exact wire format with the Android
// implementation (AiAccess app); only the tool bodies differ per environment.
#include <arpa/inet.h>
#include <netinet/in.h>
#include <sys/socket.h>
#include <sys/utsname.h>
#include <unistd.h>

#include <algorithm>
#include <cstring>
#include <fstream>
#include <iostream>
#include <sstream>
#include <string>
#include <vector>

namespace {

std::string JsonEscape(const std::string& s) {
    std::string out;
    out.reserve(s.size() + 8);
    for (unsigned char c : s) {
        switch (c) {
            case '"': out += "\\\""; break;
            case '\\': out += "\\\\"; break;
            case '\n': out += "\\n"; break;
            case '\r': out += "\\r"; break;
            case '\t': out += "\\t"; break;
            default:
                if (c < 0x20) {
                    char buf[8];
                    snprintf(buf, sizeof(buf), "\\u%04x", c);
                    out += buf;
                } else {
                    out += static_cast<char>(c);
                }
        }
    }
    return out;
}

bool ExtractString(const std::string& body, const std::string& key, std::string* out) {
    std::string pat = "\"" + key + "\"";
    size_t p = body.find(pat);
    if (p == std::string::npos) return false;
    p = body.find(':', p + pat.size());
    if (p == std::string::npos) return false;
    p = body.find('"', p);
    if (p == std::string::npos) return false;
    ++p;
    std::string val;
    while (p < body.size() && body[p] != '"') {
        if (body[p] == '\\' && p + 1 < body.size()) ++p;
        val += body[p++];
    }
    *out = val;
    return true;
}

bool ExtractInt(const std::string& body, const std::string& key, int* out) {
    std::string pat = "\"" + key + "\"";
    size_t p = body.find(pat);
    if (p == std::string::npos) return false;
    p = body.find(':', p + pat.size());
    if (p == std::string::npos) return false;
    ++p;
    while (p < body.size() && (body[p] == ' ' || body[p] == '\t')) ++p;
    bool neg = false;
    if (p < body.size() && body[p] == '-') { neg = true; ++p; }
    int v = 0; bool any = false;
    while (p < body.size() && body[p] >= '0' && body[p] <= '9') {
        v = v * 10 + (body[p++] - '0'); any = true;
    }
    if (!any) return false;
    *out = neg ? -v : v;
    return true;
}

std::string ReadFirstLine(const std::string& path, const std::string& prefix) {
    std::ifstream in(path);
    std::string line;
    while (std::getline(in, line)) {
        if (line.rfind(prefix, 0) == 0) return line.substr(prefix.size());
    }
    return "";
}

std::string ToolDeviceInfo() {
    struct utsname un {};
    uname(&un);
    std::string cpu = ReadFirstLine("/proc/cpuinfo", "model name\t: ");
    if (cpu.empty()) cpu = ReadFirstLine("/proc/cpuinfo", "model name :");
    std::string mem = ReadFirstLine("/proc/meminfo", "MemTotal:");
    std::ostringstream os;
    os << "{\"cpu\":\"" << JsonEscape(cpu) << "\",\"mem_total\":\"" << JsonEscape(mem)
       << "\",\"sysname\":\"" << JsonEscape(un.sysname) << "\",\"machine\":\"" << JsonEscape(un.machine)
       << "\",\"release\":\"" << JsonEscape(un.release) << "\"}";
    return os.str();
}

bool PathAllowed(const std::string& path) {
    if (path.find("..") != std::string::npos) return false;
    static const char* prefixes[] = {"/data/", "/mnt/", "/tmp/", "/system/etc/aitroid/", "/home/"};
    for (const char* p : prefixes) {
        if (path.rfind(p, 0) == 0) return true;
    }
    return false;
}

std::string ToolReadLogs(const std::string& body) {
    std::string path;
    int lines = 50;
    ExtractString(body, "path", &path);
    ExtractInt(body, "lines", &lines);
    if (lines <= 0 || lines > 1000) lines = 50;
    if (!PathAllowed(path)) {
        return "{\"error\":\"path_not_allowed\",\"path\":\"" + JsonEscape(path) + "\"}";
    }
    std::ifstream in(path);
    if (!in) {
        return "{\"error\":\"open_failed\",\"path\":\"" + JsonEscape(path) + "\"}";
    }
    std::vector<std::string> all;
    std::string line;
    while (std::getline(in, line)) all.push_back(line);
    size_t from = all.size() > static_cast<size_t>(lines) ? all.size() - lines : 0;
    std::string joined;
    for (size_t i = from; i < all.size(); ++i) {
        if (i > from) joined += "\n";
        joined += all[i];
    }
    return "{\"path\":\"" + JsonEscape(path) + "\",\"lines\":" + std::to_string(all.size() - from) +
           ",\"content\":\"" + JsonEscape(joined) + "\"}";
}

std::string ToolPolicyCheck(const std::string& body) {
    int tier = -1;
    std::string action;
    ExtractInt(body, "tier", &tier);
    ExtractString(body, "action", &action);
    const char* decision = "unknown_tier";
    if (tier == 0) decision = "allow";
    else if (tier == 1) decision = "allow_notify";
    else if (tier == 2) decision = "requires_approval";
    else if (tier == 3) decision = "requires_biometric";
    return std::string("{\"decision\":\"") + decision + "\",\"tier\":" + std::to_string(tier) +
           ",\"action\":\"" + JsonEscape(action) + "\"}";
}

const char* kToolList =
    "{\"tools\":["
    "{\"name\":\"get_device_info\",\"tier\":0},"
    "{\"name\":\"read_logs\",\"tier\":0},"
    "{\"name\":\"policy_check\",\"tier\":0},"
    "{\"name\":\"open_app\",\"tier\":1}"
    "]}";

std::string Dispatch(const std::string& body) {
    std::string method;
    if (!ExtractString(body, "method", &method)) {
        return "{\"error\":\"missing_method\"}";
    }
    if (method == "ping") return "{\"ok\":true}";
    if (method == "tools/list") return kToolList;
    if (method == "tools/call") {
        std::string tool;
        ExtractString(body, "name", &tool);
        if (tool == "get_device_info") return ToolDeviceInfo();
        if (tool == "read_logs") return ToolReadLogs(body);
        if (tool == "policy_check") return ToolPolicyCheck(body);
        if (tool == "open_app") {
            std::string pkg;
            ExtractString(body, "package", &pkg);
            return "{\"error\":\"not_in_this_context\",\"package\":\"" + JsonEscape(pkg) +
                   "\",\"note\":\"Android intent launch is implemented in the AiAccess app\"}";
        }
        return "{\"error\":\"unknown_tool\",\"tool\":\"" + JsonEscape(tool) + "\"}";
    }
    return "{\"error\":\"unknown_method\",\"method\":\"" + JsonEscape(method) + "\"}";
}

void SendResponse(int fd, int status, const std::string& body) {
    std::string head = "HTTP/1.1 " + std::to_string(status) + (status == 200 ? " OK" : " Error") +
                       "\r\nContent-Type: application/json\r\nContent-Length: " +
                       std::to_string(body.size()) + "\r\nConnection: close\r\n\r\n";
    std::string all = head + body;
    size_t sent = 0;
    while (sent < all.size()) {
        ssize_t n = send(fd, all.data() + sent, all.size() - sent, 0);
        if (n <= 0) break;
        sent += static_cast<size_t>(n);
    }
}

}  // namespace

int main(int argc, char** argv) {
    int port = argc > 1 ? atoi(argv[1]) : 8765;
    std::string token = argc > 2 ? argv[2] : "changeme";
    int srv = socket(AF_INET, SOCK_STREAM, 0);
    if (srv < 0) return 1;
    int one = 1;
    setsockopt(srv, SOL_SOCKET, SO_REUSEADDR, &one, sizeof(one));
    sockaddr_in addr{};
    addr.sin_family = AF_INET;
    addr.sin_port = htons(static_cast<uint16_t>(port));
    addr.sin_addr.s_addr = htonl(INADDR_LOOPBACK);
    if (bind(srv, reinterpret_cast<sockaddr*>(&addr), sizeof(addr)) != 0) return 1;
    if (listen(srv, 8) != 0) return 1;
    std::cerr << "aitroid-mcp-broker listening 127.0.0.1:" << port << std::endl;

    for (;;) {
        int fd = accept(srv, nullptr, nullptr);
        if (fd < 0) continue;
        std::string req;
        char buf[8192];
        size_t header_end = std::string::npos;
        int content_length = 0;
        while (header_end == std::string::npos) {
            ssize_t n = recv(fd, buf, sizeof(buf), 0);
            if (n <= 0) break;
            req.append(buf, static_cast<size_t>(n));
            header_end = req.find("\r\n\r\n");
            if (header_end != std::string::npos) {
                size_t p = req.find("Content-Length:");
                if (p != std::string::npos) content_length = atoi(req.c_str() + p + 15);
            }
            if (req.size() > 1 << 20) break;
        }
        if (header_end != std::string::npos) {
            std::string body = req.substr(header_end + 4);
            while (static_cast<int>(body.size()) < content_length) {
                ssize_t n = recv(fd, buf, sizeof(buf), 0);
                if (n <= 0) break;
                body.append(buf, static_cast<size_t>(n));
            }
            std::string need = "X-Aitroid-Token: " + token;
            if (req.find(need) == std::string::npos) {
                SendResponse(fd, 401, "{\"error\":\"unauthorized\"}");
            } else {
                SendResponse(fd, 200, Dispatch(body));
            }
        }
        close(fd);
    }
}
