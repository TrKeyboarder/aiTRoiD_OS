// aiTRoiD AI engine service: wraps the MNN LLM runtime for the system assistant.
// Modes:
//   aitroid-ai-engine [config.json]            stdin lines -> streamed answers, <<<END>>> per reply
//   aitroid-ai-engine [config.json] prompt.txt one-shot: read prompt file, answer to stdout, exit
// The model itself is frozen (off-the-shelf weights); system knowledge comes from
// the RAG pack injected by the caller, never from weights retrained in-tree.
#include <fstream>
#include <iostream>
#include <sstream>
#include <string>

#include "llm/llm.hpp"

using namespace MNN::Transformer;

int main(int argc, char** argv) {
    std::string config = argc > 1 ? argv[1] : "/system/etc/aitroid/model/config.json";
    Llm* llm = Llm::createLLM(config);
    if (llm == nullptr) {
        return 1;
    }
    llm->set_config("{\"tmp_path\":\"/data/aitroid/tmp\"}");
    // Thinking must stay off: with it on, the reasoning block eats the answer
    // budget and breaks the Tanı/Kanıt/Risk/Öneri/Onay template (eval 2026-12-11).
    llm->set_config("{\"jinja\":{\"context\":{\"enable_thinking\":false}}}");
    if (!llm->load()) {
        delete llm;
        return 1;
    }
    if (argc > 2) {
        std::ifstream in(argv[2]);
        std::stringstream ss;
        ss << in.rdbuf();
        llm->response(ss.str().c_str(), &std::cout, nullptr, 0);
        std::cout << std::endl;
        delete llm;
        return 0;
    }
    std::string line;
    while (std::getline(std::cin, line)) {
        if (line.empty()) {
            continue;
        }
        llm->response(line.c_str(), &std::cout, nullptr, 0);
        std::cout << "\n<<<END>>>\n" << std::flush;
    }
    delete llm;
    return 0;
}
