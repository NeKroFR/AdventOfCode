#include "Vtop.h"
#include "verilated.h"

#include <iostream>
#include <fstream>
#include <vector>
#include <string>

using namespace std;

int main(int argc, char** argv) {
    Verilated::commandArgs(argc, argv);
    Vtop* top = new Vtop;

    vector<pair<uint64_t,uint64_t>> rng;
    ifstream in("../input.txt");
    if (!in) { cerr << "no input" << endl; return 1; }
    string line;
    while (getline(in, line)) {
        if (!line.empty() && line.back() == '\r') line.pop_back();
        if (line.empty()) break;
        size_t p = line.find('-');
        rng.push_back({stoull(line.substr(0, p)), stoull(line.substr(p + 1))});
    }

    top->clk = 0; top->rst = 1; top->start = 0;
    top->n_r = (uint16_t)rng.size();
    for (size_t i = 0; i < rng.size(); i++) {
        top->lo[i] = rng[i].first;
        top->hi[i] = rng[i].second;
    }
    top->eval();

    long cycles = 0;
    auto posedge = [&]() {
        top->clk = 1; top->eval(); cycles++;
        top->clk = 0; top->eval();
    };
    top->clk = 1; top->eval();
    top->clk = 0; top->eval();
    top->rst = 0;

    top->start = 1;
    posedge();
    top->start = 0;
    int guard = 0;
    while (!top->done && guard < 10000) { posedge(); guard++; }

    cout << top->total << endl;
    cerr << "cycles=" << cycles << endl;
    delete top;
    return 0;
}
