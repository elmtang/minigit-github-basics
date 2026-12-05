#include "IndexTable.hpp"

#include <chrono>
#include <filesystem>
#include <fstream>
#include <iostream>
#include <string>
#include <system_error>

namespace fs = std::filesystem;

namespace {

fs::path makeTempRoot() {
    const auto nonce = std::chrono::steady_clock::now().time_since_epoch().count();
    const fs::path root = fs::absolute(fs::temp_directory_path() /
        ("minigit_index_table_test_" + std::to_string(nonce)));
    fs::create_directories(root);
    return root;
}

bool hasContents(const fs::path& path, const std::string& expected) {
    std::ifstream file(path, std::ios::binary);
    if (!file.is_open()) {
        return false;
    }
    const std::string contents(
        (std::istreambuf_iterator<char>(file)),
        std::istreambuf_iterator<char>());
    return contents == expected;
}

} // namespace

int main() {
    std::error_code cleanupError;
    const fs::path root = makeTempRoot();

    try {
        const fs::path existingIndex = root / ".minigit" / "index.txt";
        fs::create_directories(existingIndex.parent_path());
        {
            std::ofstream file(existingIndex, std::ios::binary);
            file << "preserve this index\n";
        }

        const minigit::IndexTable existingTable(existingIndex);
        if (!fs::is_regular_file(existingIndex) ||
            !hasContents(existingIndex, "preserve this index\n")) {
            std::cerr << "constructing with an existing index changed its contents\n";
            fs::remove_all(root, cleanupError);
            return 1;
        }

        const fs::path missingIndex = root / "missing" / ".minigit" / "index.txt";
        const minigit::IndexTable missingTable(missingIndex);
        if (fs::exists(missingIndex) || fs::exists(missingIndex.parent_path())) {
            std::cerr << "constructing with a nonexistent index created filesystem entries\n";
            fs::remove_all(root, cleanupError);
            return 1;
        }

        const fs::path relativeIndex =
            fs::path(root.filename().string()) / "nested" / "index.txt";
        const minigit::IndexTable relativeTable(relativeIndex);
        if (fs::exists(relativeIndex) || fs::exists(relativeIndex.parent_path())) {
            std::cerr << "constructing with a relative path created filesystem entries\n";
            fs::remove_all(root, cleanupError);
            return 1;
        }

        std::cout << "IndexTable constructor path tests passed\n";
    } catch (const std::exception& error) {
        std::cerr << "IndexTable constructor test threw: " << error.what() << "\n";
        fs::remove_all(root, cleanupError);
        return 1;
    }

    fs::remove_all(root, cleanupError);
    if (cleanupError) {
        std::cerr << "failed to clean up IndexTable test directory\n";
        return 1;
    }
    return 0;
}
