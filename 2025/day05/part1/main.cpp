#include "Vtop.h"
#include "verilated.h"

#include <iostream>
#include <fstream>
#include <vector>
#include <string>

using namespace std;

#ifndef LANES
#define LANES 32  // available IDs per clock, must match top/core parameter
#endif

int main(int argc, char** argv) {
    Verilated::commandArgs(argc, argv);
    Vtop* top = new Vtop;

    vector<pair<uint64_t,uint64_t>> rng;
    vector<uint64_t> ids;
    ifstream in("../input.txt");
    if (!in) { cerr << "no input" << endl; return 1; }
    string line;
    bool in_ranges = true;
    while (getline(in, line)) {
        if (!line.empty() && line.back() == '\r') line.pop_back();
        if (line.empty()) { in_ranges = false; continue; }
        if (in_ranges) {
            size_t p = line.find('-');
            rng.push_back({stoull(line.substr(0, p)), stoull(line.substr(p + 1))});
        } else {
            ids.push_back(stoull(line));
        }
    }

    top->clk = 0; top->rst = 1; top->valid = 0;
    top->n_r = (uint16_t)rng.size();
    for (size_t i = 0; i < rng.size(); i++) {
        top->lo[i] = rng[i].first;
        top->hi[i] = rng[i].second;
    }
    for (int i = 0; i < LANES; i++) top->id[i] = 0;
#if LANES > 64
    for (int w = 0; w < (LANES + 31) / 32; w++) top->mask.at(w) = 0;
#else
    top->mask = 0;
#endif
    top->eval();

    long cycles = 0;
    top->clk = 1; top->eval();
    top->clk = 0; top->eval();
    top->rst = 0;

    for (size_t i = 0; i < ids.size(); i += LANES) {
        vector<uint64_t> mb((LANES + 63) / 64, 0);
        for (int j = 0; j < LANES; j++) {
            size_t k = i + j;
            if (k < ids.size()) {
                top->id[j] = ids[k];
                mb[j / 64] |= 1ULL << (j % 64);
            } else {
                top->id[j] = 0;
            }
        }
#if LANES > 64
        for (int w = 0; w < (LANES + 31) / 32; w++)
            top->mask.at(w) = (uint32_t)(mb[w / 2] >> (32 * (w % 2)));
#else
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
