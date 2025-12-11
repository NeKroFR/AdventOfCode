#include "Vtop.h"
#include "verilated.h"

#include <iostream>
#include <fstream>
#include <vector>
#include <string>
#include <map>
#include <sstream>

using namespace std;

#ifndef LP
#define LP 8              // nodes and edges loaded per clock
#endif

int main(int argc, char** argv) {
    Verilated::commandArgs(argc, argv);
    Vtop* top = new Vtop;

    vector<string> names;                 // index -> name
    map<string,int> idx;
    vector<vector<int>> outs;
    ifstream in("../input.txt");
    if (!in) { cerr << "no input" << endl; return 1; }
    string line;
    auto id = [&](const string& s) {
        auto it = idx.find(s);
        if (it != idx.end()) return it->second;
        int n = (int)names.size();
        idx[s] = n; names.push_back(s); outs.push_back({});
        return n;
    };
    while (getline(in, line)) {
        if (!line.empty() && line.back() == '\r') line.pop_back();
        if (line.empty()) continue;
        size_t c = line.find(':');
        if (c == string::npos) continue;
        int u = id(line.substr(0, c));
        stringstream ss(line.substr(c + 1));
        string tok;
        while (ss >> tok) {
            int v = id(tok);
            outs[u].push_back(v);
        }
    }

    int N = (int)names.size();
    vector<int> ostart(N), ocnt(N), etgt;
    for (int u = 0; u < N; u++) {
        ostart[u] = (int)etgt.size();
        for (int v : outs[u]) etgt.push_back(v);
        ocnt[u] = (int)outs[u].size();
    }
    int E = (int)etgt.size();
    if (N > 1024 || E > 2048) { cerr << "graph too big for the core" << endl; return 1; }

    top->clk = 0; top->rst = 1; top->load_n = 0; top->load_e = 0; top->start = 0;
    for (int s = 0; s < LP; s++) { top->nb[s] = 0; top->eb[s] = 0; }
    top->s0 = 0; top->s1 = 0; top->s2 = 0; top->dst = 0;
    top->eval();
    top->clk = 1; top->eval();
    top->clk = 0; top->eval();
    top->rst = 0;

    long cycles = 0;
    auto posedge = [&]() {
        top->clk = 1; top->eval(); cycles++;
        top->clk = 0; top->eval();
    };

    for (int c = 0; c < N; c += LP) {
        for (int s = 0; s < LP; s++) {
            int u = c + s;
            top->nb[s] = (u < N) ? (uint32_t)((ocnt[u] << 11) | ostart[u]) : 0;
        }
        top->load_n = 1;
        posedge();
    }
    top->load_n = 0;
    for (int c = 0; c < E; c += LP) {
        for (int s = 0; s < LP; s++) {
            int e = c + s;
            top->eb[s] = (e < E) ? (uint32_t)etgt[e] : 0;
        }
        top->load_e = 1;
        posedge();
    }
    top->load_e = 0;

    top->s0 = (uint16_t)idx["svr"];
    top->s1 = (uint16_t)idx["dac"];
    top->s2 = (uint16_t)idx["fft"];
    top->dst = (uint16_t)idx["out"];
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
