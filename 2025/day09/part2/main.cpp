#include "Vtop.h"
#include "verilated.h"

#include <iostream>
#include <fstream>
#include <vector>
#include <array>
#include <cstdio>
#include <string>

using namespace std;

#ifndef L
#define L 8  // tiles loaded per clock, must match top/core parameter
#endif

int main(int argc, char** argv) {
    Verilated::commandArgs(argc, argv);
    Vtop* top = new Vtop;

    vector<array<int,2>> pts;
    ifstream in("../input.txt");
    if (!in) { cerr << "no input" << endl; return 1; }
    string line;
    while (getline(in, line)) {
        if (!line.empty() && line.back() == '\r') line.pop_back();
        if (line.empty()) continue;
        int a, b;
        if (sscanf(line.c_str(), "%d,%d", &a, &b) != 2) continue;
        pts.push_back({a, b});
    }

    top->clk = 0; top->rst = 1; top->load = 0; top->start = 0;
    for (int s = 0; s < L; s++) { top->x[s] = 0; top->y[s] = 0; }
    top->eval();
    top->clk = 1; top->eval();
    top->clk = 0; top->eval();
    top->rst = 0;

    long cycles = 0;
    auto posedge = [&]() {
        top->clk = 1; top->eval(); cycles++;
        top->clk = 0; top->eval();
    };

    for (size_t i = 0; i < pts.size(); i += L) {
        for (int s = 0; s < L; s++) {
            size_t k = i + s;
            if (k < pts.size()) {
                top->x[s] = pts[k][0];
                top->y[s] = pts[k][1];
            } else {
                top->x[s] = 0; top->y[s] = 0;
            }
        }
        top->load = 1;
        posedge();
    }
    top->load = 0;

    top->start = 1;
    posedge();
    top->start = 0;

    int guard = 0;
    while (!top->done && guard < 2000000) { posedge(); guard++; }

    cout << top->answer << endl;
    cerr << "cycles=" << cycles << endl;
    delete top;
    return 0;
}
