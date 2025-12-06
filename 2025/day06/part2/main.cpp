#include "Vtop.h"
#include "verilated.h"

#include <iostream>
#include <fstream>
#include <vector>
#include <string>
#include <algorithm>

using namespace std;

#ifndef ROWS
#define ROWS 4  // max number rows, must match top/core parameter
#endif
#ifndef LANES
#define LANES 8  // columns per clock, must match top/core parameter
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
        lines.push_back(line);
    }
    if (lines.size() < 2 || (int)lines.size() > ROWS + 1) {
        cerr << "expected at most " << ROWS + 1 << " worksheet lines" << endl;
        return 1;
    }
    int nr = (int)lines.size() - 1;  // number rows, last line is operators

    size_t W = 0;
    for (const auto& l : lines) W = max(W, l.size());
    for (auto& l : lines) l.resize(W, ' ');

    top->clk = 0; top->rst = 1; top->valid = 0;
    top->isdig = 0; top->op = 0;
    for (int i = 0; i < ROWS * LANES; i++) top->dig[i] = 0;
    top->eval();
    top->clk = 1; top->eval();
    top->clk = 0; top->eval();
    top->rst = 0;

    long cycles = 0;
    // one clock per LANES columns, plus one blank column to flush the last problem
    size_t cols   = W + 1;
    size_t chunks = (cols + LANES - 1) / LANES;
    for (size_t ch = 0; ch < chunks; ch++) {
        uint64_t isdig = 0, opv = 0;
        for (int j = 0; j < LANES; j++) {
            size_t c = ch * LANES + j;
            for (int r = 0; r < ROWS; r++) {
                char x = (c < W && r < nr) ? lines[r][c] : ' ';
                bool d = (x >= '0' && x <= '9');
                top->dig[j*ROWS + r] = d ? x - '0' : 0;
                if (d) isdig |= 1ull << (j*ROWS + r);
            }
            char oc = (c < W) ? lines[nr][c] : ' ';
            int  o  = (oc == '+') ? 1 : (oc == '*') ? 2 : 0;
            opv |= (uint64_t)o << (j*2);
        }
        top->isdig = isdig;
        top->op = opv;
        top->valid = 1;
        top->clk = 1; top->eval(); cycles++;
        top->clk = 0; top->eval();
    }

    cout << top->total << endl;
    cerr << "cycles=" << cycles << endl;
    delete top;
    return 0;
}
