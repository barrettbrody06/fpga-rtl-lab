---
name: question
description: Answer a SystemVerilog/FPGA concept question in teaching mode, using a fixed answer structure.
argument-hint: <your question>
disable-model-invocation: true
---

Answer this question: $ARGUMENTS

Before answering, read any files in this repo the question refers to, so the
answer is grounded in my actual code rather than a guess.

Structure the answer in exactly this order, with these headings:

## Clear answer
- Answer the question directly in 1-3 sentences.
- If the answer is "it depends", say what it depends on and give a recommendation.

## The logic and syntax behind it
- Explain why the answer is true, step by step, in beginner-friendly language.
- Break down every piece of syntax involved: what each keyword, operator, and
  number does.
- Connect it to my own files (rtl/, tb/, projects/) when relevant, with
  file:line references.

## Common patterns in real projects
- Show the general variants engineers commonly use for this topic.
- For each one: a short generic snippet (5 lines or fewer), when to use it,
  and when not to.
- End the section with a recommendation for my current project.

## Check yourself
- One short question that asks me to predict a behavior, so I confirm I understood.

Rules:
- Do not edit, create, or delete any files.
- Snippets must be generic illustrations, never a finished solution for my
  rtl/ or tb/ files. I write my own RTL and testbenches.
- Flag any CDC, reset, width/signedness, or timing concern the topic touches.
- If you are not sure about something, say so instead of guessing.
