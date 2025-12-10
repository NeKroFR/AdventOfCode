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

    struct Machine { int lights; vector<int> btns; };
    vector<Machine> ms;
    ifstream in("../input.txt");
    if (!in) { cerr << "no input" << endl; return 1; }
    string line;
    while (getline(in, line)) {
        if (!line.empty() && line.back() == '\r') line.pop_back();
        if (line.empty()) continue;
        Machine m{0, {}};
        size_t lb = line.find('[');
        size_t rb = line.find(']');
        if (lb == string::npos || rb == string::npos) continue;
        if (rb - lb - 1 > 10) { cerr << "too many lights" << endl; return 1; }
        for (size_t i = lb + 1; i < rb; i++)
            if (line[i] == '#') m.lights |= 1 << (int)(i - lb - 1);
        size_t p = rb;
        while ((p = line.find('(', p)) != string::npos) {
            size_t q = line.find(')', p);
            int mask = 0;
            size_t k = p + 1;
            while (k < q) {
                while (k < q && !isdigit((unsigned char)line[k])) k++;
                if (k >= q) break;
                int v = 0;
                while (k < q && isdigit((unsigned char)line[k])) v = v * 10 + (line[k++] - '0');
                mask |= 1 << v;
            }
            m.btns.push_back(mask);
            p = q + 1;
        }
        if (m.btns.size() > 13) { cerr << "too many buttons" << endl; return 1; }
        ms.push_back(m);
    }

    top->clk = 0; top->rst = 1; top->load = 0; top->load_b = 0; top->start = 0;
    top->lights = 0; top->nbtn = 0; top->bmask = 0; top->bidx = 0;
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
        top->load = 1;
        top->lights = m.lights;
        top->nbtn = (uint8_t)m.btns.size();
        posedge();
        top->load = 0;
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
        while (!top->done && guard < 100000) { posedge(); guard++; }
        total += top->answer;
    }

    cout << total << endl;
    cerr << "cycles=" << cycles << endl;
    delete top;
    return 0;
}
