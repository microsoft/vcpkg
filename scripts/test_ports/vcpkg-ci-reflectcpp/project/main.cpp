#include <optional>
#include <string>

#include <rfl.hpp>
#include <rfl/boost_serialization.hpp>
#include <rfl/yas.hpp>

struct Person
{
    std::string name;
    std::optional<int> age;
};

int main()
{
    const auto person = Person{.name = "Homer"};
    const auto from_boost = rfl::boost_serialization::read<Person>(rfl::boost_serialization::write(person)).value();
    const auto from_yas = rfl::yas::read<Person>(rfl::yas::write(person)).value();
    return from_boost.name == person.name && from_yas.name == person.name ? 0 : 1;
}
