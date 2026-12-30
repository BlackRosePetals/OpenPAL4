#pragma once

#include <string_view>

namespace pal4::vulkan {
// A driver-specific workaround, not a general Maleoon or Huawei policy.
inline constexpr bool AllowParticleInstances(bool android, std::string_view model,
                                             std::string_view renderer) noexcept {
    return !(android && (model == "HBP-AL00" || model == "HUAWEI HBP-AL00") &&
             renderer == "Maleoon 910");
}
}
