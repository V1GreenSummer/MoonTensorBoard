///|
async test "MTorch graph keeps the real gradient tape and writer metadata" {
  let dir = @fs.tmpdir(prefix="mtorch")
  defer @fs.remove(dir, recursive=true)
  let writer = SummaryWriter::open(log_dir=dir)
  defer writer.close()
  let x = @mt.Tensor::from_data([2, 1], [1, 2], requires_grad=true)
  let fc = @mtnn.Linear::new(2, 1, seed=1)
  fc.weight.data[0] = 3
  fc.weight.data[1] = -1
  fc.bias.unwrap().data[0] = 0
  let model = @mtnn.Sequential::new([fc, @mtnn.ReLU::new()])
  let y = writer.use_metadata(step=4L, walltime=22.0).add_mtorch_graph(model, x)
  assert_eq(y.data, [5.0])
  assert_true(x.grad is None)
  y.backward()
  assert_eq(x.grad, Some([3.0, -1.0]))
  assert_eq(fc.weight.grad, Some([2.0, 1.0]))
  assert_eq(fc.bias.unwrap().grad, Some([1.0]))
  writer.add_array_scalar("loss", y, step=5L)
  let records = read_events(writer.path)
  assert_eq(records.length(), 4)
  assert_true(records[1].graph_def.unwrap()[:].find(b"aten::linear") is Some(_))
  assert_eq(records[1].step, 4L)
  assert_eq(records[2].wall_time, 22.0)
  assert_true(records[3].values[0].payload is Scalar(5.0))
}

///|
async test "failed MTorch forward emits no partial graph and writer remains usable" {
  let dir = @fs.tmpdir(prefix="mtorch-fail")
  defer @fs.remove(dir, recursive=true)
  let w = SummaryWriter::open(log_dir=dir)
  defer w.close()
  let model = @mtnn.Sequential::new([
    @mtnn.ReLU::new(),
    @mtnn.Linear::new(3, 2, seed=5),
  ])
  let x = @mt.Tensor::from_data([1, 2], [1, 2])
  let failed = try {
    ignore(w.add_mtorch_graph(model, x))
    false
  } catch {
    _ => true
  }
  assert_true(failed)
  assert_eq(read_events(w.path).length(), 1)
  ignore(w.add_mtorch_module(@mtnn.GELU::new(), x))
  let records = read_events(w.path)
  assert_eq(records.length(), 3)
  assert_true(records[1].graph_def.unwrap()[:].find(b"aten::gelu") is Some(_))
}

///|
async test "nested MTorch sequences use object identity and keep gradients" {
  let dir = @fs.tmpdir(prefix="nested-mtorch")
  defer @fs.remove(dir, recursive=true)
  let w = SummaryWriter::open(log_dir=dir)
  defer w.close()
  let x = @mt.Tensor::from_data([3.0], [1, 1], requires_grad=true)
  let fc = @mtnn.Linear::new(1, 1, bias=false, seed=7)
  fc.weight.data[0] = 2.0
  let first = @mtnn.Sequential::new([fc])
  let second = @mtnn.Sequential::new([@mtnn.ReLU::new()])
  let group = @mtnn.Sequential::new([first, second])
  let root = @mtnn.Sequential::new([group])
  let y = w.add_mtorch_graph(
    root,
    x,
    submodules=[second, group, first],
    step=11L,
    walltime=4.0,
  )
  assert_eq(y.data, [6.0])
  y.backward()
  assert_eq(x.grad, Some([2.0]))
  assert_eq(fc.weight.grad, Some([3.0]))
  let events = read_events(w.path)
  assert_eq(events.length(), 3)
  assert_eq(events[1].step, 11L)
  let graph = events[1].graph_def.unwrap()
  assert_true(
    graph[:].find(b"Sequential/Sequential[0]/Sequential[0]/Linear[0]")
    is Some(_),
  )
  assert_true(
    graph[:].find(b"Sequential/Sequential[0]/Sequential[1]/ReLU[0]") is Some(_),
  )
}

///|
async test "invalid MTorch hierarchies fail before writing any graph" {
  let dir = @fs.tmpdir(prefix="invalid-mtorch")
  defer @fs.remove(dir, recursive=true)
  let w = SummaryWriter::open(log_dir=dir)
  defer w.close()
  let x = @mt.Tensor::from_data([3.0], [1, 1])
  let child = @mtnn.Sequential::new([@mtnn.ReLU::new()])
  let root = @mtnn.Sequential::new([child])
  let other = @mtnn.Sequential::new(child.modules)
  assert_true(
    (Ok(w.add_mtorch_graph(root, x, submodules=[other])) catch { e => Err(e) })
    is Err(LogError::Invalid(_)),
  )
  child.push(root)
  let rejected = (Ok(w.add_mtorch_graph(root, x, submodules=[child])) catch {
      e => Err(e)
    })
    is Err(LogError::Invalid(_))
  ignore(child.modules.pop())
  assert_true(rejected)
  assert_eq(read_events(w.path).length(), 1)
  ignore(w.add_mtorch_graph(root, x))
  let events = read_events(w.path)
  assert_true(
    events[1].graph_def.unwrap()[:].find(b"mtorch::Sequential") is Some(_),
  )
}
