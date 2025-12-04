grid = open('input.txt').read().strip().split('\n')
grid = [list(row) for row in grid]
rows = len(grid)
cols = len(grid[0])

deltas = [(-1,-1),(-1,0),(-1,1),(0,-1),(0,1),(1,-1),(1,0),(1,1)]

total = 0
while True:
    to_remove = []
    for i in range(rows):
        for j in range(cols):
            if grid[i][j] != '@':
                continue
            neigh = 0
            for di, dj in deltas:
                ni, nj = i + di, j + dj
                if 0 <= ni < rows and 0 <= nj < cols and grid[ni][nj] == '@':
                    neigh += 1
            if neigh < 4:
                to_remove.append((i, j))
    if not to_remove:
        break
    total += len(to_remove)
    for i, j in to_remove:
        grid[i][j] = '.'

print(total)
