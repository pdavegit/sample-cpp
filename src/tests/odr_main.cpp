#include <string>

std::string odr_from_tu1();
std::string odr_from_tu2();

int main()
{
    return (odr_from_tu1() == "{}" && odr_from_tu2() == "[]") ? 0 : 1;
}
