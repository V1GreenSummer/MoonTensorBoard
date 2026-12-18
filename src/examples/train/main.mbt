///|
/// Fit y = 2x + 1 with full-batch SGD.
async fn main {
  let args = @env.args()
  let dir = if args.length() > 1 { args[1] } else { "runs/train" }
  let w = @tb.SummaryWriter::create(dir)
  defer w.close()
  let x = @tensor.Tensor::from_data([-1.0, 0.0, 1.0], [3, 1])
  let y = @tensor.Tensor::from_data([-1.0, 1.0, 3.0], [3, 1])
  let model = @nn.Sequential::new([@nn.Linear::new(1, 1, seed=7)])
  let opt = @optim.SGD::new(model.params(), 0.1)
  for i = 0; i < 40; i = i + 1 {
    let step = i.to_int64()
    opt.zero_grad()
    let pred = if i == 0 {
      w.add_mtorch_graph(model, x, step~)
    } else {
      model.apply(x)
    }
    let loss = @ops.mse_loss(pred, y)
    w.add_scalar("train/loss", loss.data[0], step~)
    loss.backward()
    opt.step()
  }
  w.flush()
  println(w.path)
}
