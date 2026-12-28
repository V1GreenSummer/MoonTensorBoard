# MoonTensorBoard

MoonTensorBoard 将 [tensorboardX](https://github.com/lanpa/tensorboardX) 的训练日志功能移植到 MoonBit Native。你可以在训练时记录指标和模型结构，用 TensorBoard 对比实验曲线，也可以直接在终端读回日志。

[运行示例](src/examples/demo/main.mbt) · [公开接口](src/pkg.generated.mbti) · [写入器](src/writer/pkg.generated.mbti) · [事件读取](src/event/pkg.generated.mbti)

## 核心功能

- **训练记录**　记录损失、准确率和权重分布，保存文本、图像、音频和视频。
- **实验分析**　记录超参数、精确率与召回率曲线、嵌入向量和三维网格。
- **模型可视化**　记录 MTorch 计算图，导入 GraphDef、ONNX 和 OpenVINO IR 模型结构。
- **日志读写**　逐条校验事件，按标签和训练步数筛选日志，导出标量数据。

## 快速开始

项目使用 MoonBit Native，已在 Linux 上使用 `moonc 1.0.0-rc3` 验证。编译需要本机 C 工具链。

**安装到现有项目**

```sh
moon add V1GreenSummer/moontensorboard@0.1.3
```

**运行仓库示例**　在 MoonTensorBoard 仓库根目录运行以下命令，生成模拟训练日志并查看记录。

```sh
moon check
moon run src/examples/demo -- runs/example
moon run src/cmd/inspect -- "$(ls -t runs/example/events.out.tfevents.* | head -1)"
```

如果已安装 TensorBoard，运行 `tensorboard --logdir runs`，打开 <http://127.0.0.1:6006/> 查看曲线。对比多次实验时，为每次实验指定不同的子目录。

## 使用示例

在 `moon.pkg` 中将 `"V1GreenSummer/moontensorboard"` 导入为 `@tb`，可参考[示例配置](src/examples/demo/moon.pkg)。下面的代码记录第 42 步的损失、权重分布和备注，再读回日志并打印标签。

```moonbit
async fn main {
  let w = @tb.SummaryWriter::create("runs/train-1")
  defer w.close()
  w.add_scalar("train/loss", 0.25, step=42L)
  w.add_histogram("weights", [-1.0, 0.0, 1.0], step=42L)
  w.add_text("note", "第一个检查点", step=42L)
  w.flush()
  let reader = @tb.EventReader::open(w.path)
  defer reader.close()
  while reader.next() is Some(event) {
    for v in event.values {
      println(v.tag)
    }
  }
}
```

已有模型文件可用 [importer](src/cmd/importer) 导入。其他训练进程可通过 [stream](src/cmd/stream) 持续写入日志。

## MTorch 集成

[训练示例](src/examples/train/main.mbt) 用随机梯度下降拟合 `y = 2x + 1`，记录模型计算图和每一步的均方误差。

```sh
log=$(moon run src/examples/train -- runs/train)
moon run src/cmd/inspect -- "$log" --tag train/loss --from 5 --to 9
moon run src/cmd/inspect -- "$log" --tag train/loss --csv > loss.csv
```

`--tag` 精确匹配标签，`--from` 和 `--to` 包含两端的步数，可单独使用。`--csv` 仅输出标量，列为 `step,tag,value,wall_time`。

用 TensorBoard 打开 `runs`，在 Scalars 中查看 40 步训练的 `train/loss` 曲线。

![MTorch 训练示例在 TensorBoard 中的损失曲线](src/examples/train/tensorboard.png)

使用 [walkzzz/torch](https://github.com/walkzzz/torch.mbt) 0.1.159 时，在 `moon.pkg` 中额外导入 `"walkzzz/torch/nn" @mtnn` 和 `"walkzzz/torch/tensor" @mt`。

下例记录模型计算图和输出分数。返回的张量保留梯度关系，可以继续反向传播。

```moonbit
async fn main {
  let w = @tb.SummaryWriter::open(log_dir="runs/mtorch")
  defer w.close()
  let bn = @mtnn.BatchNorm1d::new(1)
  let model = @mtnn.Sequential::new([
    @mtnn.Linear::new(2, 1, seed=7),
    bn,
    @mtnn.Sigmoid::new(),
  ])
  let x = @mt.Tensor::from_data([1.0, 2.0], [1, 2], requires_grad=true)
  let y = w.add_mtorch_graph(model, x, batch_norms=[Batch1d(bn)], step=1L)
  w.add_array_scalar("score", y, step=1L)
  y.backward()
  assert_true(x.grad is Some(_))
}
```

## 许可证

本项目采用 MIT 许可证，移植自 [tensorboardX](https://github.com/lanpa/tensorboardX)。

[MIT 许可证](LICENSE) · [图像算法声明](src/media/NOTICE) · [协议声明](src/proto/NOTICE) · [字符数据与字体声明](src/internal/textdata/NOTICE)
