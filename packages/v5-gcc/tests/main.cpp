#include <format>
#include <stdexcept>
#include <string>
#include <vector>

int main() {
    std::vector<int> values{1, 2, 3};
    try {
        throw std::runtime_error(std::format("{} values", values.size()));
    } catch (const std::exception& error) {
        return std::string(error.what()) == "3 values" ? 0 : 1;
    }
}
