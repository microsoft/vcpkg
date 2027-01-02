#include <polymorphic_value.h>

struct Value
{
    int number = 42;
};

int main()
{
    auto value = isocpp_p0201::make_polymorphic_value<Value>();
    return value->number == 42 ? 0 : 1;
}
