all: part1/result.txt part2/result.txt
	@echo ""
	@echo "+----------------------------+"
	@echo "| Advent of Code 2025 day 11 |"
	@echo "+----------------------------+"
	@w=$$(cat part1/result.txt part2/result.txt | awk '{if(length>m)m=length}END{print m}'); printf "Part 1: %-$${w}s    %s\n" "$$(cat part1/result.txt)" "$$(cat part1/cycles.txt)"
	@w=$$(cat part1/result.txt part2/result.txt | awk '{if(length>m)m=length}END{print m}'); printf "Part 2: %-$${w}s    %s\n" "$$(cat part2/result.txt)" "$$(cat part2/cycles.txt)"
	@echo ""

part1/result.txt: part1/obj_dir/Vtop
	@cd part1 && ./obj_dir/Vtop > ../$@ 2> cycles.txt

part1/obj_dir/Vtop: part1/top.sv part1/core.sv part1/main.cpp part1/Makefile
	@cd part1 && make sim > /dev/null

part2/result.txt: part2/obj_dir/Vtop
	@cd part2 && ./obj_dir/Vtop > ../$@ 2> cycles.txt

part2/obj_dir/Vtop: part2/top.sv part2/core.sv part2/main.cpp part2/Makefile
	@cd part2 && make sim > /dev/null

clean:
	@cd part1 && make clean > /dev/null 2>&1 || true
	@cd part2 && make clean > /dev/null 2>&1 || true
	@rm -f part1/result.txt part2/result.txt part1/cycles.txt part2/cycles.txt

.PHONY: all part1 part2 clean
