import clip
import clip/arg
import clip/flag
import clip/help
import clip/opt
import feature/core.{type Reporter}
import gleam/int
import gleam/list
import shellout

type AddInput {
  AddInput(
    url: String,
    tags: String,
    excerpt: String,
    no_archival: Bool,
    offline: Bool,
    title: String,
  )
}

fn url_arg() {
  arg.new("url")
}

fn tags_opt() {
  opt.new("tags")
  |> opt.short("t")
  |> opt.default("")
  |> opt.help("Comma-separated tags for this bookmark")
}

fn excerpt_opt() {
  opt.new("excerpt")
  |> opt.short("e")
  |> opt.default("")
  |> opt.help("Custom excerpt for this bookmark")
}

fn no_archival_flag() {
  flag.new("no-archival")
  |> flag.short("a")
  |> flag.help("Save bookmark without creating offline archive")
}

fn offline_flag() {
  flag.new("offline")
  |> flag.short("o")
  |> flag.help("Save bookmark without fetching data from internet")
}

fn title_opt() {
  opt.new("title")
  |> opt.short("i")
  |> opt.default("")
  |> opt.help("Custom title for this bookmark")
}

fn add_command() {
  clip.command({
    use url <- clip.parameter
    use tags <- clip.parameter
    use excerpt <- clip.parameter
    use no_archival <- clip.parameter
    use offline <- clip.parameter
    use title <- clip.parameter
    AddInput(url:, tags:, excerpt:, no_archival:, offline:, title:)
  })
  |> clip.arg(url_arg())
  |> clip.opt(tags_opt())
  |> clip.opt(excerpt_opt())
  |> clip.flag(no_archival_flag())
  |> clip.flag(offline_flag())
  |> clip.opt(title_opt())
  |> clip.help(help.simple("!bookmark.add", "Bookmark the specified URL"))
}

pub fn execute_add(args: List(String), reporter: Reporter) {
  case add_command() |> clip.run(args) {
    Ok(input) -> add_bookmark(input, reporter)
    Error(error) -> reporter.send(error)
  }
}

fn add_bookmark(input: AddInput, reporter: Reporter) {
  let arguments = ["add", input.url]
  let arguments = optional_flag(arguments, "--tags", input.tags)
  let arguments = optional_flag(arguments, "--excerpt", input.excerpt)
  let arguments = boolean_flag(arguments, "--no-archival", input.no_archival)
  let arguments = boolean_flag(arguments, "--offline", input.offline)
  let arguments = optional_flag(arguments, "--title", input.title)

  let options = [
    shellout.SetEnvironment([#("SHIORI_HTTP_SECRET_KEY", "cli-unused")]),
  ]
  case shellout.command("shiori", arguments, ".", options) {
    Ok(output) -> reporter.send(output)
    Error(#(status, output)) -> {
      let message =
        "bookmark.add failed (exit " <> int.to_string(status) <> "): " <> output
      reporter.send(message)
    }
  }
}

fn boolean_flag(
  arguments: List(String),
  flag: String,
  enabled: Bool,
) -> List(String) {
  case enabled {
    True -> list.append(arguments, [flag])
    False -> arguments
  }
}

fn optional_flag(
  arguments: List(String),
  flag: String,
  value: String,
) -> List(String) {
  case value {
    "" -> arguments
    _ -> list.append(arguments, [flag, value])
  }
}
