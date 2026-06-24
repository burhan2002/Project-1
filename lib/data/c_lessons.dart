import '../models/lesson.dart';

const List<Lesson> cLessons = [
  Lesson(
    id: 1,
    title: 'C Introduction',
    description:
        '🔹 What is C?\nC is a general-purpose, procedural programming language created in 1972 by Dennis Ritchie at Bell Labs. Originally developed to rewrite the UNIX operating system, it quickly became one of the most widely used and influential languages in computing history.\n\n🔑 Key Characteristics\n• Compiled & Fast: Translates directly to machine code, offering near-assembly performance.\n• Procedural & Structured: Code is organized into functions and control structures (if, for, while, etc.).\n• Low-Level Access: Provides direct memory manipulation via pointers and manual memory management (malloc/free).\n• Highly Portable: Standard-compliant C code can be compiled on almost any hardware/OS.\n• Minimal Overhead: No built-in garbage collection or heavy runtime; you control exactly what runs.\n\n💡 Why Learn C?\n• Foundation of Modern Languages: Syntax and concepts heavily influenced C++, Java, C#, Python, JavaScript, and more.\n• Systems Programming: Used to build operating systems, device drivers, embedded firmware, and compilers.\n• Performance-Critical Apps: Dominates in databases, game engines, real-time systems, and IoT devices.\n• Deep Computer Science Understanding: Forces you to learn how memory, pointers, and compilation actually work.',
    codeExample: '''
#include <stdio.h>

int main() {
    printf("Hello, World!\\n");
    return 0;
}
// #include <stdio.h> → brings in standard input/output functions
// main() → program entry point
// printf() → prints text to the console

// return 0; → signals successful execution to the OS
''',
  ),
  Lesson(
    id: 2,
    title: 'C Syntax',
    description:
        'Every C program has a main function. Statements end with a semicolon.',
    codeExample: '''
#include <stdio.h>

int main() {
    printf("Syntax Example");
    return 0;
}
''',
  ),
  Lesson(
    id: 3,
    title: 'Variables and Data Types',
    description: 'C supports basic types like int, float, char and arrays.',
    codeExample: '''
#include <stdio.h>

int main() {
    int age = 30;
    float price = 9.99;
    char grade = 'A';

    printf("%c %d %.2f", grade, age, price);
    return 0;
}
''',
  ),
  Lesson(
    id: 4,
    title: 'If-Else Statements',
    description: 'Use if and else for decision making in C programs.',
    codeExample: '''
#include <stdio.h>

int main() {
    int marks = 65;
    if (marks >= 50) {
        printf("Passed");
    } else {
        printf("Failed");
    }
    return 0;
}
''',
  ),
  Lesson(
    id: 5,
    title: 'Loops in C',
    description: 'C provides for, while, and do-while loops to repeat code.',
    codeExample: '''
#include <stdio.h>

int main() {
    for (int i = 0; i < 5; i++) {
        printf("%d ", i);
    }
    return 0;
}
''',
  ),
  Lesson(
    id: 6,
    title: 'Input and Output',
    description: 'Learn how to use printf and scanf for input and output in C.',
    codeExample: '''
#include <stdio.h>

int main() {
    int num;
    printf("Enter a number: ");
    scanf("%d", &num);
    printf("You entered: %d\n", num);
    return 0;
}
''',
  ),
  Lesson(
    id: 7,
    title: 'Comments and Tokens',
    description: 'Understand comments and tokens in C programs.',
    codeExample: '''
#include <stdio.h>

int main() {
    // This is a single-line comment
    /* This is a multi-line comment */
    printf("Comments example\n");
    return 0;
}
''',
  ),
  Lesson(
    id: 8,
    title: 'Operators & Expressions',
    description:
        'Explore arithmetic, relational, logical, assignment, increment/decrement operators, and type conversion.',
    codeExample: '''
#include <stdio.h>

int main() {
    int a = 5, b = 2;
    printf("a + b = %d\n", a + b); // Arithmetic
    printf("a > b: %d\n", a > b); // Relational
    printf("a == b: %d\n", a == b); // Logical
    a += 3; // Assignment
    printf("a after += 3: %d\n", a);
    a++;
    printf("a after increment: %d\n", a);
    return 0;
}
''',
  ),
  Lesson(
    id: 9,
    title: 'Switch Statement',
    description: 'Use switch for multi-way branching in C.',
    codeExample: '''
#include <stdio.h>

int main() {
    int day = 2;
    switch(day) {
        case 1: printf("Monday\n"); break;
        case 2: printf("Tuesday\n"); break;
        default: printf("Other day\n");
    }
    return 0;
}
''',
  ),
  Lesson(
    id: 10,
    title: 'Ternary Operator',
    description:
        'Use the conditional (ternary) operator for concise decision making.',
    codeExample: '''
#include <stdio.h>

int main() {
    int a = 10, b = 20;
    int max = (a > b) ? a : b;
    printf("Max: %d\n", max);
    return 0;
}
''',
  ),
  Lesson(
    id: 11,
    title: 'Break and Continue',
    description: 'Control loop execution using break and continue.',
    codeExample: '''
#include <stdio.h>

int main() {
    for (int i = 0; i < 5; i++) {
        if (i == 2) continue;
        if (i == 4) break;
        printf("%d ", i);
    }
    return 0;
}
''',
  ),
  Lesson(
    id: 12,
    title: 'Functions in C',
    description:
        'Learn about function declaration, definition, calling, call by value/reference, and recursion.',
    codeExample: '''
#include <stdio.h>

int add(int a, int b) { return a + b; }

int main() {
    printf("Sum: %d\n", add(3, 4));
    return 0;
}
''',
  ),
  Lesson(
    id: 13,
    title: 'Arrays in C',
    description:
        'Understand 1D, 2D, and multi-dimensional arrays and basic operations.',
    codeExample: '''
#include <stdio.h>

int main() {
    int arr[3] = {1, 2, 3};
    for (int i = 0; i < 3; i++) printf("%d ", arr[i]);
    return 0;
}
''',
  ),
  Lesson(
    id: 14,
    title: 'Strings in C',
    description:
        'Work with character arrays and string functions like strlen, strcpy, strcat, strcmp.',
    codeExample: '''
#include <stdio.h>
#include <string.h>

int main() {
    char str1[20] = "Hello";
    char str2[20] = "World";
    strcat(str1, str2);
    printf("%s\n", str1);
    return 0;
}
''',
  ),
  Lesson(
    id: 15,
    title: 'Pointers in C',
    description:
        'Learn pointer basics, arithmetic, pointers with arrays/functions, and NULL pointer.',
    codeExample: '''
#include <stdio.h>

int main() {
    int x = 10;
    int *p = &x;
    printf("Value: %d\n", *p);
    return 0;
}
''',
  ),
  Lesson(
    id: 16,
    title: 'Structures & Unions',
    description:
        'Define and use structures, arrays of structures, nested structures, and unions.',
    codeExample: '''
#include <stdio.h>

struct Student {
    int id;
    char name[20];
};

int main() {
    struct Student s1 = {1, "Alice"};
    printf("%d %s\n", s1.id, s1.name);
    return 0;
}
''',
  ),
  Lesson(
    id: 17,
    title: 'File Handling in C',
    description:
        'Open, close, read, and write files using different file modes.',
    codeExample: '''
#include <stdio.h>

int main() {
    FILE *fp = fopen("test.txt", "w");
    fprintf(fp, "Hello file!\n");
    fclose(fp);
    return 0;
}
''',
  ),
  Lesson(
    id: 18,
    title: 'Memory Management',
    description:
        'Use malloc, calloc, realloc, and free for dynamic memory management.',
    codeExample: '''
#include <stdio.h>
#include <stdlib.h>

int main() {
    int *arr = (int*)malloc(5 * sizeof(int));
    for (int i = 0; i < 5; i++) arr[i] = i;
    free(arr);
    return 0;
}
''',
  ),
  Lesson(
    id: 19,
    title: 'Advanced Topics',
    description:
        'Learn about command line arguments, preprocessor directives, bitwise operators, and linked list basics.',
    codeExample: '''
#include <stdio.h>

int main(int argc, char *argv[]) {
    printf("Program name: %s\n", argv[0]);
    return 0;
}
''',
  ),
];
