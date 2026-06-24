import 'package:flutter/material.dart';

class CTutorialTopicsScreen extends StatelessWidget {
  const CTutorialTopicsScreen({super.key});

  static const Map<String, List<String>> topics = {
    'Beginner Level': [
      'Introduction to C',
      'Setting up Environment (Compiler, IDE)',
      'Structure of a C Program',
      'Variables and Data Types',
      'Input and Output (printf, scanf)',
      'Operators (Arithmetic, Relational, Logical)',
      'Type Casting',
      'Control Flow',
      'Conditional Statements (if, else, switch)',
      'Loops (for, while, do-while)',
      'Break and Continue',
    ],
    'Functions': [
      'Functions Basics',
      'Function Arguments & Return Values',
      'Recursion',
    ],
    'Arrays & Strings': [
      'Arrays (1D, 2D)',
      'Strings and String Functions',
      'Passing Arrays to Functions',
    ],
    'Pointers (Very Important)': [
      'Introduction to Pointers',
      'Pointer Arithmetic',
      'Pointers with Arrays',
      'Pointers and Functions',
    ],
    'Advanced Concepts': [
      'Structures (struct)',
      'Unions',
      'Enums',
      'File Handling (read/write files)',
    ],
    'Memory & Advanced Topics': [
      'Dynamic Memory Allocation (malloc, calloc, free)',
      'Linked Lists (basic idea)',
      'Preprocessor Directives (#define, #include)',
      'Header Files',
    ],
    'Practical / App-Focused': [
      'Error Handling Basics',
      'Simple Projects (Calculator, Student Management System)',
      'Debugging Basics',
    ],
  };

  static const String introDetail = '''
📘 Introduction to C

What is C?
C is a general-purpose programming language used to build software, operating systems, and embedded systems. It is one of the oldest and most important programming languages.

It was developed by Dennis Ritchie in 1972 at Bell Labs.

Why Learn C?
• It is the foundation of many modern languages like C++, Java, and Python
• Helps you understand how computers actually work
• Widely used in system programming (like OS, drivers)
• Very fast and efficient

Where is C Used?
• Operating Systems (like Linux)
• Embedded systems (microcontrollers, IoT devices)
• Game engines
• Compilers

Basic Features of C
• Simple and fast
• Low-level access (you can work close to hardware)
• Portable (code can run on different systems)
• Structured programming language

First C Program Example
```c
#include <stdio.h>

int main() {
    printf("Hello, World!");
    return 0;
}
```

Explanation
• #include <stdio.h> → used for input/output
• main() → starting point of every C program
• printf() → prints output
• return 0; → program ends successfully

Practice Task (for your app)
👉 Show output:
Hello, Burhan!
Welcome to C programming.
''';

  void _showTopicDetail(BuildContext context, String topic) {
    if (topic == 'Introduction to C') {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Introduction to C'),
          content: SingleChildScrollView(child: SelectableText(introDetail)),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    } else {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(topic),
          content: const Text('Details coming soon.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('C Tutorial Topics')),
      body: ListView(
        children: topics.entries.map((entry) {
          return ExpansionTile(
            title: Text(
              entry.key,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            children: entry.value
                .map(
                  (topic) => ListTile(
                    title: Text(topic),
                    onTap: () => _showTopicDetail(context, topic),
                  ),
                )
                .toList(),
          );
        }).toList(),
      ),
    );
  }
}
