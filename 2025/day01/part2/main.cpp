#include "Vtop.h"
#include "verilated.h"

#include <iostream>
#include <fstream>
#include <vector>
#include <string>

using namespace std;

#ifndef LANES
#define LANES 64  // rotations per clock, must match top/core parameter
#endif

int main(int argc, char** argv) {
    Verilated::commandArgs(argc, argv);
    Vtop* top = new Vtop;

    vector<pair<bool,int>> mv;
    ifstream in("../input.txt");
    if (!in) { cerr << "no input" << endl; return 1; }
    string line;
    while (getline(in, line)) {
        if (line.empty()) continue;
        mv.push_back({line[0] == 'R', stoi(line.substr(1))});
    }

    long cycles = 0;
    top->clk = 0; top->rst = 1; top->valid = 0;
    for (int i = 0; i < LANES; i++) top->dst[i] = 0;
#if LANES > 64
    for (int w = 0; w < (LANES + 31) / 32; w++) {
        top->dir.at(w) = 0;
        top->mask.at(w) = 0;
    }
#else
    top->dir = 0; top->mask = 0;
#endif
    top->eval();

    top->clk = 1; top->eval();
    top->clk = 0; top->eval();
    top->rst = 0;

    for (size_t i = 0; i < mv.size(); i += LANES) {
        vector<uint64_t> db((LANES + 63) / 64, 0), mb((LANES + 63) / 64, 0);
        for (int j = 0; j < LANES; j++) {
            size_t k = i + j;
            if (k < mv.size()) {
                top->dst[j] = mv[k].second;
                if (mv[k].first) db[j / 64] |= 1ULL << (j % 64);
                mb[j / 64] |= 1ULL << (j % 64);
            } else {
                top->dst[j] = 0;
            }
        }
#if LANES > 64
        for (int w = 0; w < (LANES + 31) / 32; w++) {
            top->dir.at(w)  = (uint32_t)(db[w / 2] >> (32 * (w % 2)));
            top->mask.at(w) = (uint32_t)(mb[w / 2] >> (32 * (w % 2)));
        }
#else
        top->dir = db[0];
        top->mask = mb[0];
#endif
        top->valid = 1;
        top->eval();
        top->clk = 1; top->eval(); cycles++;
        top->clk = 0; top->eval();
    }

    cout << top->count << endl;
    cerr << "cycles=" << cycles << endl;
    delete top;
    return 0;
}
