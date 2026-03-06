#include <iostream>
#include <string>
#include <vector>

class Calculator
{
private:
    std::vector<double> history;

public:
    double add(double a, double b)
    {
        double result = a + b;
        history.push_back(result);
        return result;
    }

    double subtract(double a, double b)
    {
        double result = a - b;
        history.push_back(result);
        return result;
    }

    double multiply(double a, double b)
    {
        double result = a * b;
        history.push_back(result);
        return result;
    }

    double divide(double a, double b)
    {
        if (b == 0)
        {
            throw std::invalid_argument("Division by zero!");
        }
        double result = a / b;
        history.push_back(result);
        return result;
    }

    void showHistory() const
    {
        std::cout << "\nCalculation History:\n";
        for (size_t i = 0; i < history.size(); ++i)
        {
            std::cout << i + 1 << ". " << history[i] << "\n";
        }
    }
};

int main()
{
    std::cout << "=====================================\n";
    std::cout << "   Welcome to C++ Calculator Demo\n";
    std::cout << "=====================================\n\n";

    Calculator calc;

    try
    {
        std::cout << "Performing calculations...\n\n";

        double result1 = calc.add(10, 6);
        std::cout << "10 + 6 = " << result1 << "\n";

        double result2 = calc.multiply(4, 7);
        std::cout << "4 * 7 = " << result2 << "\n";

        double result3 = calc.subtract(100, 25);
        std::cout << "100 - 25 = " << result3 << "\n";

        double result4 = calc.divide(50, 2);
        std::cout << "50 / 2 = " << result4 << "\n";

        calc.showHistory();

        std::cout << "\n✓ All calculations completed successfully!\n";
    }
    catch (const std::exception &e)
    {
        std::cerr << "✗ Error: " << e.what() << "\n";
        return 1;
    }

    return 0;
}
