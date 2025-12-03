#include "Vtop.h"
#include "verilated.h"

#include <iostream>
#include <fstream>
#include <vector>
#include <string>
#include <algorithm>

using namespace std;

auto parse = [](ifstream& in) -> vector<string> {
    vector<string> lines;
    string line;
    while (getline(in, line)) {
        size_t last = line.find_last_not_of(" \n\r\t");
        if (last == string::npos) continue;
        line.erase(last + 1);
        if (line.empty()) continue;
        lines.push_back(line);
    }
    in.close();
    return lines;
};

int main(int argc, char** argv) {
    Verilated::commandArgs(argc, argv);
    Vtop* top = new Vtop;

    vector<string> lines;
    ifstream infile("../input.txt");
    if (!infile) {
        cerr << "Error: Cannot open input.txt" << endl;
        return 1;
    }
    lines = parse(infile);

    top->clk = 0;
    top->rst = 1;
    top->valid = 0;
    top->len = 0;
    top->eval();
    top->clk = 1;
    top->eval();
    top->clk = 0;
    top->rst = 0;
    top->eval();

    unsigned long long cycles = 0;
    for (const auto& l : lines) {
        int n = (int)min<size_t>(l.size(), 100);
        for (int i = 0; i < n; ++i) top->line[i] = (unsigned char)(l[i] - '0');
        top->len = (uint16_t)n;
        top->valid = 1;
        top->clk = 1;
        top->eval();
        ++cycles;
        top->clk = 0;
        top->valid = 0;
        top->eval();
    }

    cout << top->count << endl;
    cerr << "cycles=" << cycles << endl;
    delete top;
    return 0;
}
