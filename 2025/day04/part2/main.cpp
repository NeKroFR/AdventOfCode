#include "Vtop.h"
#include "verilated.h"
#include "verilated_vcd_c.h"

#include <iostream>
#include <fstream>
#include <string>
#include <vector>

using namespace std;

static const int W = 139;  // must match top.sv parameter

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
    Verilated::traceEverOn(true);
    VerilatedVcdC* tfp = new VerilatedVcdC;
    top->trace(tfp, 99);
    tfp->open("wave.vcd");

    vector<string> lines;
    ifstream infile("../input.txt");
    if (!infile) {
        cerr << "Error: Cannot open input.txt" << endl;
        return 1;
    }
    lines = parse(infile);

    top->clk = 0;
    top->rst = 1;
    top->load = 0;
    top->start = 0;
    for (int j = 0; j < W; j++) top->row_in[j] = 0;

    vluint64_t time = 0;
    long cycles = 0;
    auto posedge = [&]() {
        top->clk = 1; top->eval(); tfp->dump(time++); cycles++;
        top->clk = 0; top->eval(); tfp->dump(time++);
    };

    top->eval(); tfp->dump(time++);
    top->clk = 1; top->eval(); tfp->dump(time++);
    top->clk = 0; top->eval(); tfp->dump(time++);
    top->clk = 1; top->eval(); tfp->dump(time++);
    top->clk = 0; top->eval(); tfp->dump(time++);
    top->rst = 0;

    for (const auto& l : lines) {
        int len = (int)l.size();
        for (int j = 0; j < W; j++)
            top->row_in[j] = (j < len && l[j] == '@') ? 1 : 0;
        top->load = 1;
        posedge();
    }
    top->load = 0;

    top->start = 1;
    posedge();
    top->start = 0;

    int guard = 0;
    while (!top->done && guard < 100000) { posedge(); guard++; }

    cout << top->count << endl;
    cerr << "cycles=" << cycles << endl;

    tfp->close();
    delete tfp;
    delete top;
    return 0;
}
