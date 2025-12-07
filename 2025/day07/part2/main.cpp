#include "Vtop.h"
#include "verilated.h"

#include <iostream>
#include <fstream>
#include <vector>
#include <string>
#include <algorithm>

using namespace std;

#ifndef W
#define W 141  // grid width, must be >= the input width
#endif
#ifndef LANES
#define LANES 8  // rows per clock, must match top/core parameter
#endif

int main(int argc, char** argv) {
    Verilated::commandArgs(argc, argv);
    Vtop* top = new Vtop;

    vector<string> lines;
    ifstream in("../input.txt");
    if (!in) { cerr << "no input" << endl; return 1; }
    string line;
    while (getline(in, line)) {
        if (!line.empty() && line.back() == '\r') line.pop_back();
        if (line.empty()) continue;
        if ((int)line.size() > W) {
            cerr << "input is wider than W=" << W << endl;
            return 1;
        }
        lines.push_back(line);
    }
    for (auto& l : lines) l.resize(W, '.');

    top->clk = 0; top->rst = 1; top->valid = 0;
    for (int i = 0; i < W * LANES; i++) { top->row_in[i] = 0; top->beam_in[i] = 0; }
    top->eval();
    top->clk = 1; top->eval();
    top->clk = 0; top->eval();
    top->rst = 0;

    long cycles = 0;
    size_t rows   = lines.size();
    size_t chunks = (rows + LANES - 1) / LANES;
    for (size_t ch = 0; ch < chunks; ch++) {
        for (int k = 0; k < LANES; k++) {
            size_t r = ch * LANES + k;
            for (int c = 0; c < W; c++) {
                char x = (r < rows) ? lines[r][c] : '.';
                top->row_in[k*W + c]  = (x == '^');
                top->beam_in[k*W + c] = (r == 0 && x == 'S');
            }
        }
        top->valid = 1;
        top->clk = 1; top->eval(); cycles++;
        top->clk = 0; top->eval();
    }

    cout << top->total << endl;
    cerr << "cycles=" << cycles << endl;
    delete top;
    return 0;
}
