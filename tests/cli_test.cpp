#include "genesis/cli.hpp"

#include <iostream>
#include <vector>
#include <string>
#include <cmath>

using namespace genesis;

SimulationConfig parse(
    std::vector<std::string> arguments)
{
    std::vector<char*> argv;

    for (auto& argument : arguments)
        argv.push_back(argument.data());

    return parse_cli(
        static_cast<int>(argv.size()),
        argv.data()
    );
}

void require(bool condition, const char* message)
{
    if (!condition)
        throw std::runtime_error(message);
}

void expect_failure(
    std::vector<std::string> arguments)
{
    try {
        parse(arguments);
    } catch (const std::exception&) {
        return;
    }

    throw std::runtime_error(
        "Expected CLI parsing failure"
    );
}

int main()
{
    try {
        auto defaults = parse({"genesis"});

        require(
            defaults.nx == 2048,
            "Incorrect defaults"
        );

        auto config = parse({
            "genesis",
            "--nx", "4096",
            "--ny", "2048",
            "--chord", "512",
            "--re", "1000",
            "--steps", "200000",
            "--aoa", "5",
            "--output", "output/fine"
        });

        require(config.nx == 4096, "NX mismatch");
        require(config.ny == 2048, "NY mismatch");
        require(config.chord == 512, "Chord mismatch");
        require(config.steps == 200000, "Steps mismatch");
        require(config.angle_of_attack == 5, "AoA mismatch");

        require(
            config.output_directory == "output/fine",
            "Output mismatch"
        );

        expect_failure({"genesis", "--nx"});
        expect_failure({"genesis", "--unknown", "1"});
        expect_failure({"genesis", "--nx", "abc"});
        expect_failure({"genesis", "--nx", "1024abc"});
        expect_failure({"genesis", "--re", "0"});
        expect_failure({"genesis", "--velocity", "nan"});
        expect_failure({"genesis", "--velocity", "inf"});
        expect_failure({"genesis", "--steps", "-1"});
        expect_failure({"genesis", "--aoa", "45"});
        expect_failure({"genesis", "--output", ""});

        std::cout << "[PASS] CLI parser tests\n";
        return 0;

    } catch (const std::exception& e) {
        std::cerr << "[FAIL] " << e.what() << '\n';
        return 1;
    }
}
