/*
 * Copyright (C) 2026 The LineageOS Project
 * SPDX-License-Identifier: Apache-2.0
 */

#include "PcRenderNodes.h"

#include <cutils/properties.h>

#include <dirent.h>
#include <fstream>
#include <stdlib.h>

#include <algorithm>
#include <string>
#include <utility>
#include <vector>

namespace android::pc {

namespace {

constexpr char kRenderPrefix[] = "renderD";
constexpr char kDriverKey[] = "DRIVER=";
constexpr char kXeDriver[] = "xe";
constexpr char kXeSwitch[] = "persist.vendor.pc.hwvideo.xe";

std::vector<std::string> listRenderNodes() {
    std::vector<std::pair<unsigned long, std::string>> numberedNodes;
    DIR *directory = opendir("/dev/dri");
    if (directory == nullptr) return {};

    while (dirent *entry = readdir(directory)) {
        const std::string name(entry->d_name);
        if (name.compare(0, sizeof(kRenderPrefix) - 1, kRenderPrefix) != 0) continue;

        const char *number = name.c_str() + sizeof(kRenderPrefix) - 1;
        if (*number == '\\0') continue;
        char *end = nullptr;
        const unsigned long minor = strtoul(number, &end, 10);
        if (end == number || *end != '\\0') continue;

        numberedNodes.emplace_back(minor, "/dev/dri/" + name);
    }
    closedir(directory);

    std::sort(numberedNodes.begin(), numberedNodes.end(),
              [](const auto &left, const auto &right) { return left.first < right.first; });

    std::vector<std::string> nodes;
    nodes.reserve(numberedNodes.size());
    for (auto &entry : numberedNodes) nodes.push_back(std::move(entry.second));
    return nodes;
}

}  // namespace

std::string readDriverName(const char *node) {
    const std::string name = std::string(node).substr(std::string(node).rfind('/') + 1);
    std::ifstream uevent("/sys/class/drm/" + name + "/device/uevent");
    std::string line;
    while (std::getline(uevent, line)) {
        if (line.starts_with(kDriverKey)) return line.substr(sizeof(kDriverKey) - 1);
    }
    return "";
}

bool isHwDecodeHeldBack(const char *node) {
    return readDriverName(node) == kXeDriver && !property_get_bool(kXeSwitch, false);
}

std::optional<PcRenderNode> findRenderNode(const PcNodeProbe &probe) {
    // Enumerate what the kernel actually exposed. DRM minor numbers are dynamically allocated;
    // a fixed renderD128..135 range misses valid nodes on systems with more devices.
    for (const std::string &node : listRenderNodes()) {
        std::optional<PcNodeCaps> caps = probe(node.c_str());
        if (caps) return PcRenderNode{node, *caps};
    }
    return std::nullopt;
}

}  // namespace android::pc
