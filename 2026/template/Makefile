all: part1/result.txt part2/result.txt
	@echo ""
	@echo "+----------------------------+"
	@echo "| Advent of Code 2026 day {day_number} |"
	@echo "+----------------------------+"
	@echo "Part 1: $$(cat part1/result.txt)"
	@echo "Part 2: $$(cat part2/result.txt)"
	@echo ""

part1/result.txt: part1/main.tcl
	@cd part1 && tclsh main.tcl > ../$@

part2/result.txt: part2/main.tcl
	@cd part2 && tclsh main.tcl > ../$@

part1:
	@cd part1 && tclsh main.tcl

part2:
	@cd part2 && tclsh main.tcl

clean:
	@rm -f part1/result.txt part2/result.txt

.PHONY: all part1 part2 clean
