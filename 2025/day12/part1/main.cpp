#include "Vtop.h"
#include "verilated.h"

#include <iostream>
#include <fstream>
#include <vector>
#include <string>
#include <sstream>

using namespace std;

#ifndef L
#define L 8               // regions per clock
#endif

int main(int argc, char** argv) {
    Verilated::commandArgs(argc, argv);
    Vtop* top = new Vtop;

    vector<int> sarea;
    vector<array<int,8>> regions;   // w, h, six counts
    ifstream in("../input.txt");
    if (!in) { cerr << "no input" << endl; return 1; }
    string line;
    bool in_shapes = true;
    int shape_area = 0;
    while (getline(in, line)) {
        if (!line.empty() && line.back() == '\r') line.pop_back();
        if (line.empty()) { if (shape_area) { sarea.push_back(shape_area); shape_area = 0; } continue; }
        if (line.find(':') != string::npos && line.back() == ':') {
            if (shape_area) { sarea.push_back(shape_area); shape_area = 0; }
            in_shapes = true;
            continue;
        }
        if (in_shapes && line.find('x') == string::npos) {
            for (char c : line) if (c == '#') shape_area++;
            continue;
        }
        size_t c = line.find(':');
        if (c == string::npos) continue;
        string left = line.substr(0, c);
        size_t x = left.find('x');
        if (x == string::npos) continue;
        in_shapes = false;
        int w = stoi(left.substr(0, x)), h = stoi(left.substr(x + 1));
        if (w > 63 || h > 63) { cerr << "region too wide for the core" << endl; return 1; }
        array<int,8> r{};
        r[0] = w; r[1] = h;
        stringstream ss(line.substr(c + 1));
        int v, i = 2;
        while (ss >> v && i < 8) {
            if (v > 127) { cerr << "count too large for the core" << endl; return 1; }
            r[i++] = v;
        }
        regions.push_back(r);
    }
    if (shape_area) sarea.push_back(shape_area);

    top->clk = 0; top->rst = 1; top->load_s = 0; top->load_r = 0; top->start = 0; top->rvalid = 0;
    for (int i = 0; i < 6; i++) top->sarea[i] = 0;
    for (int s = 0; s < L; s++) top->rdata[s] = 0;
    top->eval();
    top->clk = 1; top->eval();
    top->clk = 0; top->eval();
    top->rst = 0;

    long cycles = 0;
    auto posedge = [&]() {
        top->clk = 1; top->eval(); cycles++;
        top->clk = 0; top->eval();
    };

    top->load_s = 1;
    for (size_t i = 0; i < sarea.size() && i < 6; i++) top->sarea[i] = sarea[i];
    posedge();
    top->load_s = 0;

    top->start = 1;
    posedge();
    top->start = 0;

    for (size_t i = 0; i < regions.size(); i += L) {
        for (int s = 0; s < L; s++) {
            size_t k = i + s;
            if (k < regions.size()) {
                uint64_t v = (uint64_t)regions[k][0] | ((uint64_t)regions[k][1] << 6);
                for (int j = 0; j < 6; j++)
                    v |= (uint64_t)(regions[k][2 + j] & 0x7F) << (12 + 7 * j);
                top->rdata[s] = v;
            } else {
                top->rdata[s] = 0;
            }
        }
        top->rvalid = 0;
        for (int s = 0; s < L; s++)
            if (i + s < regions.size()) top->rvalid |= (1u << s);
        top->load_r = 1;
        posedge();
    }
    top->load_r = 0;
    posedge();

    int guard = 0;
    while (!top->done && guard < 10000) { posedge(); guard++; }

    cout << top->answer << endl;
    cerr << "cycles=" << cycles << endl;
    delete top;
    return 0;
}
