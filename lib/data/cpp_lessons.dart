import '../models/lesson.dart';

const List<Lesson> cppLessons = [
  Lesson(
    id: 1,
    title: 'C++ Introduction & History',
    description: '''🔹 What is C++?
C++ is a cross-platform language that can be used to create high-performance applications. It was developed by Bjarne Stroustrup at Bell Labs in 1979 as an extension to the C language.

🔹 Why Use C++?
- It gives programmers a high level of control over system resources and memory.
- It supports Object-Oriented Programming (OOP), which provides a clear structure and allows code to be reused, lowering development costs.
- C++ is very portable and is often used for multi-device, multi-platform app development.
- It is heavily used in game development (e.g., Unreal Engine), GUI apps, operating systems, and high-frequency trading.

🔹 Difference between C and C++:
The main difference is that C++ supports classes and objects (Object-Oriented), while C does not. C++ also has a richer standard library (STL).

Source: Adapted from W3Schools and GeeksforGeeks.''',
    codeExample: '''#include <iostream>
using namespace std;

int main() {
  cout << "Hello C++ World!";
  return 0;
}''',
  ),
  Lesson(
    id: 2,
    title: 'C++ Syntax & Output',
    description: '''🔹 C++ Syntax Breakdown
1. `#include <iostream>`: A header file library that lets us work with input and output objects, such as `cout`.
2. `using namespace std`: Means that we can use names for objects and variables from the standard library.
3. `int main()`: The main function. Code execution starts here.
4. `cout`: Pronounced "see-out". Used together with the insertion operator `<<` to output/print text.
5. `return 0;`: Ends the main function.

🔹 Output (`cout`)
You can add as many `cout` objects as you want. However, note that it does not insert a new line at the end of the output.
To insert a new line, you can use the `\\n` character or `endl`.

🔹 Omitting Namespace:
You might see C++ code without the standard namespace library. In that case, you must use `std::` before `cout` and `string`.''',
    codeExample: '''#include <iostream>

int main() {
  std::cout << "Learning C++ Syntax!\\n";
  std::cout << "This is on a new line." << std::endl;
  return 0;
}''',
  ),
  Lesson(
    id: 3,
    title: 'Variables, Types & Input',
    description: '''🔹 Variables in C++
A variable is a container for storing data values.
Syntax: `type variableName = value;`

🔹 Basic Data Types
- `int`: Stores integers (whole numbers).
- `double`: Stores floating point numbers, with decimals.
- `char`: Stores single characters, surrounded by single quotes.
- `string`: Stores text, surrounded by double quotes.
- `bool`: Stores values with two states: true or false.

🔹 User Input (`cin`)
`cin` is a predefined variable that reads data from the keyboard with the extraction operator `>>`.
Unlike C's `scanf`, you do not need to specify data formats (`%d`, `%f`), `cin` automatically figures it out based on the variable's type.''',
    codeExample: '''#include <iostream>
#include <string>
using namespace std;

int main() {
  int age;
  string name;

  cout << "Enter your first name: ";
  cin >> name; // Get user input
  
  cout << "Enter your age: ";
  cin >> age;  // Get user input
  
  cout << "Hello " << name << ", you are " << age << " years old.";
  return 0;
}''',
  ),
  Lesson(
    id: 4,
    title: 'Conditions (If...Else)',
    description: '''🔹 Conditional Statements
C++ uses `if`, `else if`, and `else` to perform different actions based on different conditions.

1. `if`: specifies a block of code to be executed if a condition is true.
2. `else`: specifies a block of code to be executed if the condition is false.
3. `else if`: specifies a new condition to test, if the first condition is false.

🔹 Short Hand If...Else (Ternary Operator)
There is also a short-hand if else, which is known as the ternary operator because it consists of three operands. It can be used to replace multiple lines of code with a single line.
Syntax: `variable = (condition) ? expressionTrue : expressionFalse;`''',
    codeExample: '''#include <iostream>
using namespace std;

int main() {
  int time = 20;
  
  // Standard if-else
  if (time < 18) {
    cout << "Good day.\\n";
  } else {
    cout << "Good evening.\\n";
  }
  
  // Ternary operator
  string result = (time < 18) ? "Good day." : "Good evening.";
  cout << result;
  
  return 0;
}''',
  ),
  Lesson(
    id: 5,
    title: 'Loops (While, For)',
    description: '''🔹 Loops in C++
Loops can execute a block of code as long as a specified condition is reached.

🔹 While Loop
Loops through a block of code as long as a specified condition is `true`.

🔹 For Loop
When you know exactly how many times you want to loop through a block of code, use the `for` loop instead of a `while` loop.
Syntax:
```cpp
for (statement 1; statement 2; statement 3) {
  // code block
}
```

🔹 Range-Based For Loop (C++11)
There is also a "for-each" loop, which is used exclusively to loop through elements in an array or container (like `vector`).''',
    codeExample: '''#include <iostream>
using namespace std;

int main() {
  // Traditional for loop
  for (int i = 0; i < 5; i++) {
    cout << i << " ";
  }
  cout << "\\n";

  // Range-based for loop (C++11)
  int myNumbers[5] = {10, 20, 30, 40, 50};
  for (int i : myNumbers) {
    cout << i << " ";
  }
  
  return 0;
}''',
  ),
  Lesson(
    id: 6,
    title: 'Arrays & Strings',
    description: '''🔹 Arrays
Arrays are used to store multiple values in a single variable.
To declare an array, define the variable type, specify the name of the array followed by square brackets and specify the number of elements it should store:
`string cars[4];`

🔹 C++ Strings
Strings are used for storing text. In C++, `string` is an object, which contains functions that can perform certain operations on strings.
- `#include <string>` is required.
- **Length**: `txt.length()` or `txt.size()`
- **Accessing Characters**: `txt[0]`
- **Concatenation**: `string firstName + " " + string lastName`

🔹 User Input with Spaces
If you use `cin`, it considers a space as a terminating character. To read a full line of text, use the `getline()` function.''',
    codeExample: '''#include <iostream>
#include <string>
using namespace std;

int main() {
  string cars[4] = {"Volvo", "BMW", "Ford", "Mazda"};
  cout << "First car: " << cars[0] << "\\n";

  string fullName;
  cout << "Type your full name: ";
  getline(cin, fullName);
  
  cout << "Your name is: " << fullName << "\\n";
  cout << "Length of name: " << fullName.length();
  
  return 0;
}''',
  ),
  Lesson(
    id: 7,
    title: 'Functions & Parameters',
    description: '''🔹 Functions
A function is a block of code which only runs when it is called.

🔹 Declaration and Definition
A C++ function consist of two parts:
- Declaration: the return type, the name of the function, and parameters.
- Definition: the body of the function.
Note: If a user-defined function is declared after `main()`, you must provide a prototype before `main()`.

🔹 Default Parameters
You can also use a default parameter value, by using the equals sign (`=`). If we call the function without an argument, it uses the default value.

🔹 Pass By Reference
You can also pass a reference to the function. This can be useful when you need to change the value of the arguments.''',
    codeExample: '''#include <iostream>
using namespace std;

// Function with default parameter
void myFunction(string country = "Norway") {
  cout << country << "\\n";
}

// Pass by reference
void swapNums(int &x, int &y) {
  int z = x;
  x = y;
  y = z;
}

int main() {
  myFunction("Sweden");
  myFunction(); // Uses default "Norway"
  
  int a = 10, b = 20;
  swapNums(a, b);
  cout << "a: " << a << ", b: " << b;
  
  return 0;
}''',
  ),
  Lesson(
    id: 8,
    title: 'Pointers & References',
    description: '''🔹 References (`&`)
A reference variable is a "reference" to an existing variable, and it is created with the `&` operator. It acts as an alias.

🔹 Pointers (`*`)
A pointer is a variable that stores the memory address as its value.
A pointer variable points to a data type (like `int` or `string`) of the same type, and is created with the `*` operator.

🔹 Dereferencing
When used in a declaration, `*` creates a pointer variable.
When not in declaration, it act as a dereference operator, returning the value of the variable the pointer points to.

Why use pointers? They are essential for dynamic memory allocation, performance optimization, and implementing complex data structures.''',
    codeExample: '''#include <iostream>
#include <string>
using namespace std;

int main() {
  string food = "Pizza";
  string &meal = food;    // reference to food
  string* ptr = &food;    // pointer to food

  cout << food << "\\n";  // Outputs Pizza
  cout << meal << "\\n";  // Outputs Pizza
  cout << ptr << "\\n";   // Outputs Memory Address
  cout << *ptr << "\\n";  // Outputs Pizza (Dereferencing)

  return 0;
}''',
  ),
  Lesson(
    id: 9,
    title: 'OOP: Classes and Objects',
    description: '''🔹 Object-Oriented Programming
OOP makes code easier to maintain, modify and debug. It promotes the "DRY" (Don't Repeat Yourself) principle.

🔹 Classes and Objects
- **Class**: A template for objects. It contains attributes (variables) and methods (functions).
- **Object**: An instance of a class.

🔹 Access Specifiers
- `public`: members are accessible from outside the class.
- `private`: members cannot be accessed (or viewed) from outside the class.
- `protected`: members cannot be accessed from outside, but can be accessed in inherited classes.
By default, all members in a class are `private`.

🔹 Creating a Class:
Use the `class` keyword. Access members using the dot syntax (`.`).''',
    codeExample: '''#include <iostream>
using namespace std;

class Car {
  public: // Access specifier
    string brand;   
    string model;
    int year;
    
    // Method/function inside the class
    void honk() {
      cout << "Tuut, tuut! \\n";
    }
};

int main() {
  Car myCar; // Create an object
  myCar.brand = "BMW";
  myCar.model = "X5";
  myCar.year = 1999;

  cout << myCar.brand << " " << myCar.model << "\\n";
  myCar.honk();
  return 0;
}''',
  ),
  Lesson(
    id: 10,
    title: 'OOP: Constructors',
    description: '''🔹 What is a Constructor?
A constructor is a special method that is automatically called when an object of a class is created.
It is typically used to initialize new objects and their data members.

🔹 Rules for Constructors:
1. It must have the exact same name as the class.
2. It does not have a return type (not even `void`).
3. It can take parameters, which is useful for setting initial values for attributes.

🔹 Multiple Constructors:
Like regular functions, constructors can be overloaded. You can have multiple constructors as long as they have different parameters.''',
    codeExample: '''#include <iostream>
using namespace std;

class Car {
  public:
    string brand;
    string model;
    int year;
    
    // Constructor with parameters
    Car(string b, string m, int y) {
      brand = b;
      model = m;
      year = y;
    }
};

int main() {
  // Create objects and call the constructor with different values
  Car car1("BMW", "X5", 1999);
  Car car2("Ford", "Mustang", 1969);

  cout << car1.brand << " " << car1.model << "\\n";
  cout << car2.brand << " " << car2.model << "\\n";
  return 0;
}''',
  ),
  Lesson(
    id: 11,
    title: 'OOP: Encapsulation',
    description: '''🔹 What is Encapsulation?
Encapsulation is the concept of "hiding" sensitive data from users. To achieve this, you must:
1. Declare class variables/attributes as `private`.
2. Provide `public` "get" and "set" methods to access and update the value of a `private` variable.

🔹 Why Encapsulation?
- Better control of class attributes and methods.
- Class variables can be made read-only (if you only use the get method), or write-only (if you only use the set method).
- Increased security of data.

This is a fundamental principle of Object-Oriented Programming.''',
    codeExample: '''#include <iostream>
using namespace std;

class Employee {
  private:
    // Private attribute
    int salary;

  public:
    // Setter
    void setSalary(int s) {
      if (s >= 0) { // Add validation
        salary = s;
      }
    }
    // Getter
    int getSalary() {
      return salary;
    }
};

int main() {
  Employee myObj;
  myObj.setSalary(50000);
  cout << "Salary: " << myObj.getSalary();
  return 0;
}''',
  ),
  Lesson(
    id: 12,
    title: 'OOP: Inheritance',
    description: '''🔹 What is Inheritance?
Inheritance allows us to define a class that inherits all the methods and properties from another class.
- **Derived class (child)**: the class that inherits from another class.
- **Base class (parent)**: the class being inherited from.

To inherit from a class, use the `:` symbol.

🔹 Why use Inheritance?
- It is useful for code reusability: reuse attributes and methods of an existing class when you create a new class.

🔹 Multilevel & Multiple Inheritance
- Multilevel: A class can inherit from a child class.
- Multiple: A class can inherit from more than one base class (using comma-separated list).''',
    codeExample: '''#include <iostream>
using namespace std;

// Base class
class Vehicle {
  public:
    string brand = "Ford";
    void honk() {
      cout << "Tuut, tuut! \\n";
    }
};

// Derived class
class Car: public Vehicle {
  public:
    string model = "Mustang";
};

int main() {
  Car myCar;
  myCar.honk();
  cout << myCar.brand + " " + myCar.model;
  return 0;
}''',
  ),
  Lesson(
    id: 13,
    title: 'OOP: Polymorphism',
    description: '''🔹 What is Polymorphism?
Polymorphism means "many forms", and it occurs when we have many classes that are related to each other by inheritance.
It allows us to perform a single action in different ways.

🔹 Function Overriding & Virtual Functions
If the base class and derived class have a function with the same name, the derived class will override the base class method.
To ensure the correct method is called when using pointers to a base class, use the `virtual` keyword in the base class.

🔹 Why Polymorphism?
It allows you to define one interface and have multiple implementations. The code becomes cleaner and more scalable.''',
    codeExample: '''#include <iostream>
using namespace std;

class Animal {
  public:
    virtual void animalSound() {
      cout << "The animal makes a sound \\n";
    }
};

class Pig : public Animal {
  public:
    void animalSound() override {
      cout << "The pig says: wee wee \\n";
    }
};

int main() {
  Animal* myAnimal = new Animal();
  Animal* myPig = new Pig();

  myAnimal->animalSound();
  myPig->animalSound(); // Calls Pig's sound due to 'virtual'

  delete myAnimal;
  delete myPig;
  return 0;
}''',
  ),
  Lesson(
    id: 14,
    title: 'Exception Handling',
    description: '''🔹 Try, Catch, Throw
Exception handling in C++ consist of three keywords: `try`, `throw` and `catch`.

1. `try`: Allows you to define a block of code to be tested for errors while it is being executed.
2. `throw`: Throws an exception when a problem is detected. It lets you create a custom error.
3. `catch`: Allows you to define a block of code to be executed if an error occurs in the try block.

🔹 Catch Any Exception
If you do not know the `throw` type used in the try block, you can use the "three dots" syntax `catch (...)` to catch any exception.''',
    codeExample: '''#include <iostream>
using namespace std;

int main() {
  try {
    int age = 15;
    if (age >= 18) {
      cout << "Access granted - you are old enough.";
    } else {
      throw (age); // Throw an integer exception
    }
  }
  catch (int myNum) {
    cout << "Access denied - You must be at least 18 years old.\\n";
    cout << "Age is: " << myNum;
  }
  return 0;
}''',
  ),
  Lesson(
    id: 15,
    title: 'Standard Template Library (STL)',
    description: '''🔹 What is the STL?
The Standard Template Library (STL) is a set of C++ template classes to provide common programming data structures and functions such as lists, stacks, arrays, etc.

🔹 Containers
Containers store data. Common ones include:
- `vector`: A dynamic array that can grow and shrink in size.
- `list`: A doubly-linked list.
- `map`: A collection of key/value pairs.

🔹 Algorithms
Algorithms act on containers. They provide the means to perform initialization, sorting, searching, etc.

🔹 Iterators
Iterators are used to step through the elements of collections of objects. They are like pointers used to access elements.''',
    codeExample: '''#include <iostream>
#include <vector>
#include <algorithm> // For sort()
using namespace std;

int main() {
  // Create a vector
  vector<string> cars = {"Volvo", "BMW", "Ford", "Mazda"};
  
  // Add an element
  cars.push_back("Tesla");

  // Sort the vector
  sort(cars.begin(), cars.end());

  // Loop through using an iterator / range-based for
  for (string car : cars) {
    cout << car << "\\n";
  }
  
  return 0;
}''',
  ),
];
