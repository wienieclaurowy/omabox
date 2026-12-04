import QtQuick
import Quickshell.Io
import "Model.js" as Model

// omabox CLI calls, one at a time and in order. Arguments go on stdin (--args-on-stdin), never argv, which every local
// user can read: they carry feed URLs (private feeds hold tokens), source names, mute words and what the user reads.
Process {
  id: queue
  property int seconds: Model.CLI_SECONDS
  // { args, done(code, text), input }; the first one is running. input: a line the command reads, an X token.
  property var jobs: []

  function run(args, done, input) {
    jobs = jobs.concat([{ args: args, done: done, input: input ? input + "\n" : "" }])
    next()
  }

  function waiting(commands) {
    return jobs.some(function(job) { return commands.indexOf(job.args[0]) >= 0 })
  }

  function next() {
    if (running || jobs.length === 0) return
    stdinEnabled = true
    running = true
  }

  command: Model.bounded([Model.localPath(Qt.resolvedUrl("bin/omabox")), "--args-on-stdin"], Model.CLI_OUTPUT_BYTES, seconds)
  // Turning stdin off closes it after these lines.
  onStarted: {
    write(JSON.stringify(jobs[0].args) + "\n" + jobs[0].input)
    stdinEnabled = false
  }
  stdout: StdioCollector {
    waitForEnd: true
    onStreamFinished: {
      var result = Model.splitCliOutput(text, Tr)
      var done = queue.jobs[0].done
      queue.jobs = queue.jobs.slice(1)
      done(result.code, result.text)
      queue.next()
    }
  }
}
