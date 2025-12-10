#include "Vtop.h"
#include "verilated.h"

#include <iostream>
#include <fstream>
#include <vector>
#include <string>
#include <cstdio>

using namespace std;

int main(int argc, char** argv) {
    Verilated::commandArgs(argc, argv);
    Vtop* top = new Vtop;

    struct Machine { vector<int> jolts; vector<int> btns; };
    vector<Machine> ms;
    ifstream in("../input.txt");
    if (!in) { cerr << "no input" << endl; return 1; }
    string line;
    while (getline(in, line)) {
        if (!line.empty() && line.back() == '\r') line.pop_back();
        if (line.empty()) continue;
        Machine m;
        size_t lb = line.find('{');
        size_t rb = line.find('}');
        if (lb == string::npos || rb == string::npos) continue;
        int v = 0;
        for (size_t i = lb + 1; i < rb; i++) {
            if (line[i] == ',') { m.jolts.push_back(v); v = 0; }
            else if (isdigit((unsigned char)line[i])) v = v * 10 + (line[i] - '0');
        }
        m.jolts.push_back(v);
        if (m.jolts.size() > 10) { cerr << "too many counters" << endl; return 1; }
        size_t p = line.find(']');
        while ((p = line.find('(', p)) != string::npos) {
            size_t q = line.find(')', p);
            int mask = 0;
            size_t k = p + 1;
            while (k < q) {
                while (k < q && !isdigit((unsigned char)line[k])) k++;
                if (k >= q) break;
                int c = 0;
                while (k < q && isdigit((unsigned char)line[k])) c = c * 10 + (line[k++] - '0');
                mask |= 1 << c;
            }
            m.btns.push_back(mask);
            p = q + 1;
        }
        if (m.btns.size() > 13) { cerr << "too many buttons" << endl; return 1; }
        ms.push_back(m);
    }

    top->clk = 0; top->rst = 1;
    top->load_t = 0; top->load_b = 0; top->start = 0;
    top->jolt = 0; top->jidx = 0; top->bmask = 0; top->bidx = 0;
    top->eval();
    top->clk = 1; top->eval();
    top->clk = 0; top->eval();
    top->rst = 0;

    long cycles = 0;
    auto posedge = [&]() {
        top->clk = 1; top->eval(); cycles++;
        top->clk = 0; top->eval();
    };

    long total = 0;
    for (auto& m : ms) {
        for (size_t i = 0; i < m.jolts.size(); i++) {
            top->load_t = 1;
            top->jolt = (uint16_t)m.jolts[i];
            top->jidx = (uint8_t)i;
            posedge();
        }
        top->load_t = 0;
        for (size_t j = 0; j < m.btns.size(); j++) {
            top->load_b = 1;
            top->bmask = m.btns[j];
            top->bidx = (uint8_t)j;
            posedge();
        }
        top->load_b = 0;
        top->start = 1;
        posedge();
        top->start = 0;
        int guard = 0;
        while (!top->done && guard < 2000000) { posedge(); guard++; }
        total += top->answer;
    }

    cout << total << endl;
    cerr << "cycles=" << cycles << endl;
    delete top;
    return 0;
}
