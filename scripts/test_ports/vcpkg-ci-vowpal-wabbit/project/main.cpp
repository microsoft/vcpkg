#include "vw/config/options_cli.h"
#include "vw/core/example.h"
#include "vw/core/learner.h"
#include "vw/core/parse_example.h"
#include "vw/core/vw.h"

#include <string>
#include <vector>

int main()
{
    auto vw = VW::initialize(VW::make_unique<VW::config::options_cli>(std::vector<std::string>{"--quiet"}));

    auto* ex = VW::read_example(*vw, "1 | a b");
    vw->learn(*ex);
    vw->finish_example(*ex);

    ex = VW::read_example(*vw, "| a b");
    vw->predict(*ex);
    const float prediction = ex->pred.scalar;
    vw->finish_example(*ex);
    vw->finish();

    return prediction > 0.0f ? 0 : 1;
}
