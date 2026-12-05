#pragma once

#include <filesystem>
#include <set>
#include <string>

namespace minigit {

class IndexTable {
public:
    explicit IndexTable(const std::filesystem::path& indexFile);

private:
    std::filesystem::path indexFile_;
    std::set<std::string> entries_;
};

} // namespace minigit
