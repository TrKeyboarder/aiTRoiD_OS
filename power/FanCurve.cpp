#include "FanCurve.h"

#include <array>

#include <android-base/logging.h>
#include <android-base/parseint.h>
#include <android-base/properties.h>
#include <android-base/strings.h>

#include "Sysfs.h"

namespace pc::power {
namespace {

constexpr char kHwmon[] = "/sys/class/hwmon";
constexpr char kCurveDriver[] = "asus_custom_fan_curve";
// MacBooks: the SMC runs the fans itself and only keeps them above fanN_min.
constexpr char kAppleDriver[] = "applesmc";
// What fanN_min held before our first write, comma separated by fan, so a HAL that died while the
// fans were raised gives the firmware's value back instead of taking ours as the original.
constexpr char kAppleMinProp[] = "vendor.pc.power.fan_min_original";
// Cool raises the floor this far from the firmware's minimum towards the fan's maximum.
constexpr int kAppleCoolPercent = 30;
constexpr int kPoints = 8;
// asus-wmi: 1 runs the custom curve, 2 puts the firmware's curve of the current profile back.
constexpr char kCustom[] = "1";
constexpr char kFirmware[] = "2";

struct CurveValues {
    FanCurve curve;
    const char* name;
    // Eight points: temperature in degrees Celsius, fan duty from 0 to 255.
    std::array<int, kPoints> temps;
    std::array<int, kPoints> duty;
};

const std::array<CurveValues, 3>& curveTable() {
    static const std::array<CurveValues, 3> table = {{
            {FanCurve::kAuto, "auto", {}, {}},
            // Quiet: fans off up to 45 degrees, slow until 70, full only near the limit.
            {FanCurve::kQuiet, "quiet", {35, 45, 55, 62, 70, 78, 86, 95}, {0, 0, 40, 64, 90, 128, 180, 255}},
            // Cool: fans early and fast, for long loads.
            {FanCurve::kCool, "cool", {30, 40, 50, 58, 65, 72, 80, 90}, {50, 70, 100, 128, 160, 200, 235, 255}},
    }};
    return table;
}

const CurveValues& valuesOf(FanCurve curve) {
    for (const CurveValues& values : curveTable()) {
        if (values.curve == curve) return values;
    }
    return curveTable()[0];
}

std::string deviceNamed(const char* driver) {
    for (const std::string& hwmon : listDir(kHwmon)) {
        const std::string dir = std::string(kHwmon) + "/" + hwmon;
        if (readValue(dir + "/name") == driver) return dir;
        // applesmc registers a bare hwmon device: its name and fanN_* files live on the platform device.
        if (readValue(dir + "/device/name") == driver) return dir + "/device";
    }
    return "";
}

std::string curveDevice() {
    return deviceNamed(kCurveDriver);
}

// fan1 is the left fan and fan2 the right one of a MacBook; every fan with a settable floor.
std::vector<std::string> appleFans(const std::string& device) {
    std::vector<std::string> found;
    for (int fan = 1; fan <= 3; fan++) {
        const std::string prefix = device + "/fan" + std::to_string(fan);
        if (exists(prefix + "_min") && exists(prefix + "_max")) found.push_back(prefix);
    }
    return found;
}

// The firmware's floor of each fan, as found before the first write of ours.
std::vector<int> appleOriginalMins(const std::vector<std::string>& fans) {
    std::vector<int> mins;
    for (const std::string& word : android::base::Split(android::base::GetProperty(kAppleMinProp, ""), ",")) {
        int value = 0;
        if (android::base::ParseInt(word, &value)) mins.push_back(value);
    }
    if (mins.size() == fans.size()) return mins;
    mins.clear();
    for (const std::string& fan : fans) {
        int value = 0;
        android::base::ParseInt(readValue(fan + "_min"), &value);
        mins.push_back(value);
    }
    std::vector<std::string> words;
    for (int value : mins) words.push_back(std::to_string(value));
    android::base::SetProperty(kAppleMinProp, android::base::Join(words, ","));
    return mins;
}

void applyAppleFans(const std::string& device, FanCurve curve) {
    const std::vector<std::string> fans = appleFans(device);
    const std::vector<int> original = appleOriginalMins(fans);
    for (size_t index = 0; index < fans.size(); index++) {
        int max = 0;
        android::base::ParseInt(readValue(fans[index] + "_max"), &max);
        const int floor = original[index];
        const int raised = floor + (max - floor) * kAppleCoolPercent / 100;
        writeValue(fans[index] + "_min", std::to_string(curve == FanCurve::kCool && max > floor ? raised : floor));
    }
}

// pwm1 is the CPU fan, pwm2 the GPU's, pwm3 a third one where the laptop has it.
std::vector<std::string> fans(const std::string& device) {
    std::vector<std::string> found;
    for (int fan = 1; fan <= 3; fan++) {
        const std::string pwm = device + "/pwm" + std::to_string(fan);
        if (exists(pwm + "_enable")) found.push_back(pwm);
    }
    return found;
}

void writeCurve(const std::string& pwm, const CurveValues& values) {
    for (int point = 0; point < kPoints; point++) {
        const std::string prefix = pwm + "_auto_point" + std::to_string(point + 1);
        writeValue(prefix + "_temp", std::to_string(values.temps[point]));
        writeValue(prefix + "_pwm", std::to_string(values.duty[point]));
    }
    writeValue(pwm + "_enable", kCustom);
}

}  // namespace

const char* fanCurveName(FanCurve curve) {
    return valuesOf(curve).name;
}

FanCurve parseFanCurve(const std::string& name) {
    for (const CurveValues& values : curveTable()) {
        if (name == values.name) return values.curve;
    }
    return FanCurve::kAuto;
}

bool hasFanCurves() {
    const std::string device = curveDevice();
    if (!device.empty() && !fans(device).empty()) return true;
    const std::string apple = deviceNamed(kAppleDriver);
    return !apple.empty() && !appleFans(apple).empty();
}

void applyFanCurve(FanCurve curve) {
    const std::string device = curveDevice();
    if (device.empty()) {
        const std::string apple = deviceNamed(kAppleDriver);
        if (!apple.empty()) applyAppleFans(apple, curve);
        return;
    }
    const CurveValues& values = valuesOf(curve);
    LOG(INFO) << "fan curve " << values.name;
    for (const std::string& pwm : fans(device)) {
        if (curve == FanCurve::kAuto) {
            writeValue(pwm + "_enable", kFirmware);
            continue;
        }
        writeCurve(pwm, values);
    }
}

}  // namespace pc::power
