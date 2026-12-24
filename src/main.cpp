#include "json_logger.h"
#include "json_printer.h"

#include <boost/iostreams/filter/gzip.hpp>
#include <boost/iostreams/filtering_streambuf.hpp>
#include <boost/program_options.hpp>
#include <fstream>
#include <iostream>
#include <log4cxx/logger.h>
#include <stdexcept>
#include <string>

namespace {

std::string program_name(const char* argv0)
{
    if (argv0 == nullptr || argv0[0] == '\0') {
        return "main_app";
    }
    const std::string path(argv0);
    const std::size_t slash = path.find_last_of('/');
    if (slash == std::string::npos) {
        return path;
    }
    return path.substr(slash + 1);
}

std::string read_string_from_gz_file(const std::string& gz_file)
{
    std::ifstream file(gz_file.c_str(), std::ios_base::in | std::ios_base::binary);
    if (!file) {
        throw std::runtime_error("Cannot open input file " + gz_file);
    }
    boost::iostreams::filtering_streambuf<boost::iostreams::input> in;
    in.push(boost::iostreams::gzip_decompressor());
    in.push(file);
    std::istream unzipped(&in);
    std::string result;
    char buf[4096];
    while (unzipped) {
        unzipped.read(buf, sizeof(buf));
        const std::streamsize n = unzipped.gcount();
        if (n <= 0) {
            break;
        }
        if (result.size() + static_cast<std::size_t>(n) > kMaxJsonInputBytes) {
            throw std::runtime_error("JSON input too large");
        }
        result.append(buf, static_cast<std::size_t>(n));
    }
    if (unzipped.bad()) {
        throw std::runtime_error("gzip error: failed to read " + gz_file);
    }
    return result;
}

}  // namespace

int main(int argc, char* argv[])
{
    try {
        namespace po = boost::program_options;
        po::options_description desc("Options");
        desc.add_options()
            ("help,h", "Print help message")
            ("input,i", po::value<std::string>()->required(), "input gzip json file")
            ("output,o", po::value<std::string>()->required(), "output json file");
        po::variables_map vm;
        po::store(po::command_line_parser(argc, argv).options(desc).run(), vm);
        if (vm.count("help")) {
            std::cout << "Usage: " << program_name(argc > 0 ? argv[0] : nullptr)
                      << " --input input.json.gz --output output.json" << '\n';
            return 0;
        }
        po::notify(vm);
        const std::string gz = vm["input"].as<std::string>();
        init_logger("./log4cxx.cfg");
        log4cxx::LoggerPtr logger(log4cxx::Logger::getLogger("main"));
        const std::string s = read_string_from_gz_file(gz);
        LOG4CXX_INFO(logger, gz + " " + std::to_string(s.size()) + " bytes");
        const std::string output_file = vm["output"].as<std::string>();
        JsonPrinter p(s);
        const std::string pretty = p.print();
        std::ofstream ofs(output_file);
        if (!ofs) {
            throw std::runtime_error("Cannot create output file " + output_file);
        }
        ofs << pretty << '\n';
        if (!ofs) {
            throw std::runtime_error("Failed to write output file " + output_file);
        }
        LOG4CXX_INFO(logger, output_file + " created");
    } catch (const boost::program_options::required_option& e) {
        std::cerr << "Error: " << e.what() << '\n';
        return 1;
    } catch (const std::exception& e) {
        std::cerr << "Exception " << e.what() << '\n';
        return 1;
    } catch (...) {
        std::cerr << "Unknown Exception\n";
        return 1;
    }
    return 0;
}
