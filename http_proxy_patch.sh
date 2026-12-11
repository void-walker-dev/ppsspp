python3 - << 'EOF'
import pathlib, re

# 1. HTTPClient.h: 增加 useProxy_ 标记
h_path = pathlib.Path("Common/Net/HTTPClient.h")
h_text = h_path.read_text(encoding="utf-8")
if "useProxy_" not in h_text:
    h_text, n = re.subn(
        r'([ \t]*int port_ = -1;)',
        r'\1\n\tbool useProxy_ = false;',
        h_text,
        count=1,
    )
    assert n == 1, "HTTPClient.h pattern not found"
    h_path.write_text(h_text, encoding="utf-8")
    print("Patched Common/Net/HTTPClient.h")

# 2. HTTPClient.cpp: Resolve 指向 ICAS3 代理，SendRequestWithData 改为完整代理 URL
c_path = pathlib.Path("Common/Net/HTTPClient.cpp")
c_text = c_path.read_text(encoding="utf-8")
if "fd53:7cb8:383:3::108" not in c_text:
    c_text, n1 = re.subn(
        r'([ \t]*)std::string err;\r?\n[ \t]*if \(!net::DNSResolve\(processedHostname\.c_str\(\), port_str, &resolved_, err, type\)\)',
        r'\1useProxy_ = false;\n'
        r'\1const char *resolveHost = processedHostname.c_str();\n'
        r'\1const char *resolvePort = port_str;\n'
        r'\1if (host_ != "127.0.0.1" && host_ != "localhost" && host_ != "::1" && host_ != "fd53:7cb8:383:3::108") {\n'
        r'\1\tuseProxy_ = true;\n'
        r'\1\tresolveHost = "fd53:7cb8:383:3::108";\n'
        r'\1\tresolvePort = "50007";\n'
        r'\1}\n'
        r'\1std::string err;\n'
        r'\1if (!net::DNSResolve(resolveHost, resolvePort, &resolved_, err, type))',
        c_text,
        count=1,
    )
    assert n1 == 1, "HTTPClient.cpp Resolve pattern not found"

    c_text, n2 = re.subn(
        r'([ \t]*)buffer\.Printf\(tpl,\r?\n'
        r'[ \t]*method, req\.resource\.c_str\(\), HTTP_VERSION,\r?\n'
        r'[ \t]*host_\.c_str\(\),',
        r'\1std::string resource = req.resource;\n'
        r'\1std::string hostHeader = host_;\n'
        r'\1if (port_ != 80 && port_ > 0) {\n'
        r'\1\thostHeader += ":" + std::to_string(port_);\n'
        r'\1}\n'
        r'\1if (useProxy_ && !resource.empty() && resource[0] == \'/\') {\n'
        r'\1\tresource = "http://" + hostHeader + resource;\n'
        r'\1}\n'
        r'\1buffer.Printf(tpl,\n'
        r'\1\tmethod, resource.c_str(), HTTP_VERSION,\n'
        r'\1\thostHeader.c_str(),',
        c_text,
        count=1,
    )
    assert n2 == 1, "HTTPClient.cpp SendRequestWithData pattern not found"
    c_path.write_text(c_text, encoding="utf-8")
    print("Patched Common/Net/HTTPClient.cpp")
EOF
git diff --stat
