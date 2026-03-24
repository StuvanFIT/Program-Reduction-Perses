#include <stdio.h>

int add(int a, int b) {
    return a + b;
}

int multiply(int a, int b) {
    return a * b;
}

int helper_one(int x) {
    int temp = multiply(x, 2);
    return temp + 1;
}

int helper_two(int x) {
    int temp = add(x, 10);
    return temp - 5;
}

int unused_function(int x) {
    return x * x * x;
}

int main() {
    int a = 5;
    int b = helper_one(a);
    int c = helper_two(b);
    int d = add(a, b);
    int e = multiply(c, d);
    printf("result: %d\n", e);
    // This division by zero is the "bug" we want to preserve
    int bad = a / 0;
    return 0;
}