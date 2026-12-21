/*
 * Copyright (C) 2026 The LineageOS Project
 * SPDX-License-Identifier: Apache-2.0
 */

#include "PcRenderNodes.h"

#include <cutils/properties.h>

#include <dirent.h>
#include <fstream>
#include <glob.h>
#include <limits.h>
#include <stdlib.h>

#include <algorithm>
#include <array>
#include <string>
#include <utility>
#include <vector>

namespace android::pc {

namespace {

constexpr char kRenderPrefix[] = "renderD";
constexpr char kDriverKey[] = "DRIVER=";
constexpr char kXeDriver[] = "xe";
constexpr char kXeSwitch[] = "persist.vendor.pc.hwvideo.xe";

std::string resolveDevicePath(const std::string &path) {
    std::array<char, PATH_MAX> resolved{};
    if (realpath(path.c_str(), resolved.data()) == nullptr) return {};
    return resolved.data();
}

// Match minigbm's gbm_mesa selection: the connected internal panel's DRM device wins.
// A desktop/VM without an internal panel uses the first render node, as minigbm does.
std::string findPanelDevicePath(bool *hasConnectedPanel) {
    constexpr std::array<const char *, 3> kPanelPatterns = {
            "/sys/class/drm/card*-eDP-*/status",
            "/sys/class/drm/card*-LVDS-*/status",
            "/sys/class/drm/card*-DSI-*/status",
    };
    *hasConnectedPanel = false;
    for (const char *pattern : kPanelPatterns) {
        glob_t found{};
        if (glob(pattern, 0, nullptr, &found) != 0) {
            globfree(&found);
            continue;
        }
        for (size_t i = 0; i < found.gl_pathc; ++i) {
            std::ifstream status(found.gl_pathv[i]);
            std::string state;
            if (!std::getline(status, state) || state != "connected") continue;
            *hasConnectedPanel = true;
            const std::string connector(found.gl_pathv[i]);
            const std::string device = connector.substr(0, connector.rfind('/')) + "/device";
            const std::string resolved = resolveDevicePath(device);
            globfree(&found);
            return resolved;
        }
        globfree(&found);
    }
    return {};
}

std::vector<std::string> listRenderNodes() {
    std::vector<std::pair<unsigned long, std::string>> numberedNodes;
    DIR *directory = opendir("/dev/dri");
    if (directory == nullptr) return {};

    while (dirent *entry = readdir(directory)) {
        const std::string name(entry->d_name);
        if (name.compare(0, sizeof(kRenderPrefix) - 1, kRenderPrefix) != 0) continue;

        const char *number = name.c_str() + sizeof(kRenderPrefix) - 1;
        if (*number == '\0') continue;
        char *end = nullptr;
        const unsigned long minor = strtoul(number, &end, 10);
        if (end == number || *end != '\0') continue;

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
    // DRM minor numbers are dynamically allocated; enumerate the nodes actually exposed.
    const std::vector<std::string> nodes = listRenderNodes();
    if (nodes.empty()) return std::nullopt;

    bool hasConnectedPanel = false;
    const std::string panelDevice = findPanelDevicePath(&hasConnectedPanel);
    if (hasConnectedPanel) {
        // Gralloc allocates on the GPU driving the internal panel. Never silently switch to a
        // different GPU when this one lacks a codec: its dma-bufs may not be importable there.
        if (panelDevice.empty()) return std::nullopt;
        for (const std::string &node : nodes) {
            const std::string name = node.substr(node.rfind('/') + 1);
            if (resolveDevicePath("/sys/class/drm/" + name + "/device") != panelDevice) continue;
            const std::optional<PcNodeCaps> caps = probe(node.c_str());
            return caps ? std::optional<PcRenderNode>(PcRenderNode{node, *caps}) : std::nullopt;
        }
        return std::nullopt;
    }

    // Without an internal panel, minigbm's GBM-Mesa backend uses the first render node.
    // Probe only that node so Codec2 cannot allocate decoder surfaces on a different GPU.
    const std::string &node = nodes.front();
    const std::optional<PcNodeCaps> caps = probe(node.c_str());
    return caps ? std::optional<PcRenderNode>(PcRenderNode{node, *caps}) : std::nullopt;
}

}  // namespace android::pc
