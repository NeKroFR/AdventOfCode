grid = open('input.txt').read().strip().split('\n')

rows = len(grid)
cols = len(grid[0])

count = 0
deltas = [(-1,-1),(-1,0),(-1,1),(0,-1),(0,1),(1,-1),(1,0),(1,1)]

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
            count += 1

print(count)
