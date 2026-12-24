#define BOOST_TEST_MODULE json_printer
#include <boost/test/unit_test.hpp>

#include "json_logger.h"
#include "json_printer.h"

#include <stdexcept>
#include <string>

namespace {

bool print_throws(const std::string& input)
{
    try {
        JsonPrinter printer(input);
        printer.print();
        return false;
    } catch (const std::runtime_error&) {
        return true;
    }
}

}  // namespace

BOOST_AUTO_TEST_CASE(pretty_prints_object)
{
    JsonPrinter printer("{\"program\":\"main\",\"purpose\":\"docker test\"}");
    BOOST_CHECK_EQUAL(
        printer.print(),
        "{\n"
        "    \"program\": \"main\",\n"
        "    \"purpose\": \"docker test\"\n"
        "}");
}

BOOST_AUTO_TEST_CASE(pretty_prints_empty_object_and_array)
{
    BOOST_CHECK_EQUAL(JsonPrinter("{}").print(), "{}");
    BOOST_CHECK_EQUAL(JsonPrinter("[]").print(), "[]");
}

BOOST_AUTO_TEST_CASE(pretty_prints_array_values)
{
    JsonPrinter printer("[1,true,null,\"x\"]");
    BOOST_CHECK_EQUAL(
        printer.print(),
        "[\n"
        "    1,\n"
        "    true,\n"
        "    null,\n"
        "    \"x\"\n"
        "]");
}

BOOST_AUTO_TEST_CASE(pretty_prints_nested_structures)
{
    JsonPrinter printer("{\"a\":{\"b\":[1,2]}}");
    BOOST_CHECK_EQUAL(
        printer.print(),
        "{\n"
        "    \"a\": {\n"
        "        \"b\": [\n"
        "            1,\n"
        "            2\n"
        "        ]\n"
        "    }\n"
        "}");
}

BOOST_AUTO_TEST_CASE(ignores_surrounding_whitespace)
{
    BOOST_CHECK_EQUAL(
        JsonPrinter("  { \"a\" : 1 }  ").print(),
        "{\n"
        "    \"a\": 1\n"
        "}");
}

BOOST_AUTO_TEST_CASE(pretty_prints_unicode_escape)
{
    JsonPrinter printer("{\"s\":\"caf\\u00e9\"}");
    BOOST_CHECK_EQUAL(
        printer.print(),
        "{\n"
        "    \"s\": \"café\"\n"
        "}");
}

BOOST_AUTO_TEST_CASE(preserves_duplicate_keys)
{
    JsonPrinter printer("{\"a\":1,\"a\":2}");
    BOOST_CHECK_EQUAL(
        printer.print(),
        "{\n"
        "    \"a\": 1,\n"
        "    \"a\": 2\n"
        "}");
}

BOOST_AUTO_TEST_CASE(pretty_prints_scalar_roots)
{
    BOOST_CHECK_EQUAL(JsonPrinter("123").print(), "123");
    BOOST_CHECK_EQUAL(JsonPrinter("\"hi\"").print(), "\"hi\"");
    BOOST_CHECK_EQUAL(JsonPrinter("true").print(), "true");
    BOOST_CHECK_EQUAL(JsonPrinter("null").print(), "null");
}

BOOST_AUTO_TEST_CASE(rejects_invalid_json)
{
    BOOST_CHECK(print_throws(""));
    BOOST_CHECK(print_throws("{"));
    BOOST_CHECK(print_throws("{\"a\":}"));
    BOOST_CHECK(print_throws("not json"));
    BOOST_CHECK(print_throws("{\"a\":1} trailing"));
}

BOOST_AUTO_TEST_CASE(rejects_utf8_bom)
{
    const std::string bom_json = std::string("\xEF\xBB\xBF") + "{\"a\":1}";
    BOOST_CHECK(print_throws(bom_json));
}

BOOST_AUTO_TEST_CASE(rejects_embedded_nul)
{
    const std::string input = std::string("{\"a\":1}") + '\0' + "{\"b\":2}";
    BOOST_CHECK(print_throws(input));
}

BOOST_AUTO_TEST_CASE(rejects_invalid_utf8)
{
    const std::string input = std::string("{\"s\":\"") + '\xff' + "\"}";
    BOOST_CHECK(print_throws(input));
}

BOOST_AUTO_TEST_CASE(preserves_number_text)
{
    BOOST_CHECK_EQUAL(JsonPrinter("0.10000000000000001").print(), "0.10000000000000001");
    BOOST_CHECK_EQUAL(JsonPrinter("1e20").print(), "1e20");
    BOOST_CHECK_EQUAL(
        JsonPrinter("{\"n\":1e20}").print(),
        "{\n"
        "    \"n\": 1e20\n"
        "}");
}

BOOST_AUTO_TEST_CASE(rejects_oversized_input)
{
    const std::string input(kMaxJsonInputBytes + 1, '1');
    BOOST_CHECK(print_throws(input));
    try {
        JsonPrinter printer(input);
        printer.print();
        BOOST_FAIL("oversized input did not throw");
    } catch (const std::runtime_error& e) {
        BOOST_CHECK(std::string(e.what()).find("too large") != std::string::npos);
    }
}

BOOST_AUTO_TEST_CASE(init_logger_loads_existing_config)
{
    BOOST_CHECK_NO_THROW(init_logger("log4cxx.cfg"));
}

BOOST_AUTO_TEST_CASE(init_logger_falls_back_when_config_is_missing)
{
    BOOST_CHECK_NO_THROW(init_logger("missing-log4cxx.cfg"));
}
