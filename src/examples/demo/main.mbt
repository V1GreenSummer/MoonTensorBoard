///|
async fn main {
  let args = @env.args()
  let dir = if args.length() > 1 { args[1] } else { "runs/demo" }
  let w = @tb.SummaryWriter::create(dir)
  defer w.close()
  for i = 0; i < 24; i = i + 1 {
    let x = (i + 1).to_double()
    w.add_scalars(
      { "train/loss": 1.0 / x, "eval/accuracy": 1.0 - 0.6 / x },
      step=i.to_int64(),
    )
  }
  w.add_scalar("metrics/zero", 0.0, step=24L, walltime=1700000000.25)
  w.add_histogram("weights", [-2.0, -1.0, 0.0, 1.0, 2.0], bins=4, step=24L)
  w.add_text("note", "MoonBit 训练完成 🚀", step=24L)
  w.add_tensor("features", [1.0, 2.0, 3.0, 4.0], shape=[2, 2], step=24L)
  w.add_histogram("auto", [-2.0, -1.0, 0.0, 1.0, 2.0], step=24L)
  let pixels = Buffer()
  for y = 0; y < 160; y = y + 1 {
    for x = 0; x < 160; x = x + 1 {
      pixels.write_byte(x.to_byte())
      pixels.write_byte(y.to_byte())
      pixels.write_byte((255 - x).to_byte())
    }
  }
  w.add_image("gradient", pixels.to_bytes(), width=160, height=160)
  w.add_line_plot(
    "loss_plot",
    Array::makei(24, i => 1.0 / (i + 1).to_double()),
    title="LOSS",
  )
  w.add_image_with_boxes(
    "labeled",
    pixels.to_bytes(),
    [{ left: 30, top: 40, right: 100, bottom: 120, }],
    width=160,
    height=160,
    labels=["cat 98%"],
  )
  w.add_image_with_boxes(
    "detection",
    pixels.to_bytes(),
    [{ left: 30, top: 40, right: 100, bottom: 120, }],
    width=160,
    height=160,
  )
  w.add_video(
    "clip",
    Array::makei(8, k => {
      Bytes::makei(32 * 32 * 3, i => if i / 3 % 32 / 4 == k { 255 } else { 0 })
    }),
    width=32,
    height=32,
  )
  w.add_images(
    "grid",
    [b"\xff", b"\x00", b"\x80"],
    width=1,
    height=1,
    channels=1,
    columns=2,
  )
  w.add_audio(
    "tone",
    Array::makei(8000, i => [0.0, 0.5, 1.0, 0.5, 0.0, -0.5, -1.0, -0.5][i % 8]),
    sample_rate=8000,
  )
  w.add_graph_nodes([
    { name: "input", op: "Placeholder", inputs: [], },
    { name: "relu", op: "Relu", inputs: ["input"], },
  ])
  w.add_pr_curve(
    "classifier",
    [true, false, true, false],
    [0.95, 0.7, 0.6, 0.1],
    thresholds=5,
  )
  w.add_embedding(
    "词向量",
    [[1.0, 0.0], [0.0, 1.0], [0.5, 0.5]],
    labels=["猫", "狗", "兔"],
    step=24L,
  )
  w.add_custom_scalars({
    "Model": { "Scores": Multiline(["eval/accuracy", "train/loss"]) },
  })
  w.add_mesh(
    "triangle",
    [0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 1.0, 0.0],
    faces=[0, 1, 2],
    colors=b"\xff\x00\x00\x00\xff\x00\x00\x00\xff",
  )
  w.add_hparams(
    { "lr": Number(0.01), "optimizer": Text("Adam"), "shuffle": Flag(true) },
    { "score": 0.975 },
    step=24L,
  )
  w.flush()
  println(w.path)
}
