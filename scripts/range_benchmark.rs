// Included only in a temporary copy of the desktop runtime test module.
#[tokio::test(flavor = "multi_thread", worker_threads = 2)]
#[ignore]
async fn verified_range_report() {
    use ymlink_core::files::MAX_READ_BYTES;
    struct Scratch(PathBuf);
    impl Drop for Scratch {
        fn drop(&mut self) {
            let _ = std::fs::remove_dir_all(&self.0);
        }
    }
    let dir =
        Scratch(std::env::temp_dir().join(format!("ym-range-{:016x}", rand::random::<u64>())));
    std::fs::create_dir(&dir.0).unwrap();
    let data: Vec<u8> = (0..(16u32 << 20))
        .map(|i| i.wrapping_mul(2654435761).to_le_bytes()[1])
        .collect();
    std::fs::write(dir.0.join("film.bin"), &data).unwrap();
    let block = MAX_READ_BYTES as usize;
    let depth = if block == 16384 { 4 } else { 16 };
    for _ in 0..3 {
        let (shared, mut writer, mut rx, _reader, server, _commands) = isolated_file_server().await;
        shared
            .catalog
            .lock()
            .unwrap()
            .add("share".into(), "test".into(), &dir.0)
            .unwrap();
        let version = match shared.catalog.lock().unwrap().handle(FileRequest::Stat {
            share_id: "share".into(),
            path: "film.bin".into(),
        }) {
            FileResponse::Stat { entry } => entry.version.unwrap(),
            _ => panic!("missing sample"),
        };
        let mut pending = std::collections::HashMap::new();
        let mut first = None;
        let chunks = data.len().div_ceil(block);
        let mut sent = 0;
        let mut offsets: Vec<usize> = (0..chunks).map(|i| i * block).collect();
        offsets.extend((0..25).map(|i| ((i * 7 + 19) % 25) * (data.len() - 16384) / 25));
        let mut seeks = Vec::new();
        let start = Instant::now();
        let mut sequential = 0.0;
        for completed in 0..offsets.len() {
            let seek = completed >= chunks;
            let begin = Instant::now();
            while sent < (if seek { completed + 1 } else { chunks })
                && pending.len() < (if seek { 1 } else { depth.min(2 + completed) })
            {
                let offset = offsets[sent];
                let length = if seek {
                    16384
                } else {
                    block.min(data.len() - offset)
                };
                sent += 1;
                pending.insert(sent as u64, (offset, length));
                writer
                    .send(&Message::FileRequest {
                        v: VERSION,
                        id: sent as u64,
                        request: FileRequest::Read {
                            share_id: "share".into(),
                            path: "film.bin".into(),
                            version: version.clone(),
                            offset: offset as u64,
                            length: length as u32,
                        },
                    })
                    .await
                    .unwrap();
            }
            match next(&mut rx, &mut writer).await {
                Message::FileResponse {
                    v: VERSION,
                    id,
                    response:
                        FileResponse::Read {
                            offset,
                            total,
                            data: bytes,
                            version: actual,
                            eof,
                        },
                } => {
                    let (pos, n) = pending.remove(&id).expect("duplicate/unknown reply");
                    assert_eq!(offset, pos as u64);
                    assert_eq!(total, data.len() as u64);
                    assert_eq!(actual, version);
                    assert_eq!(eof, pos + n == data.len());
                    assert_eq!(bytes.as_slice(), &data[pos..pos + n]);
                    if id == 1 {
                        first = Some(start.elapsed().as_secs_f64() * 1000.0);
                    }
                    if seek {
                        seeks.push(begin.elapsed().as_secs_f64() * 1000.0);
                    }
                }
                _ => panic!("unexpected response"),
            }
            if completed + 1 == chunks {
                sequential = start.elapsed().as_secs_f64();
            }
        }
        assert!(pending.is_empty());
        seeks.sort_by(f64::total_cmp);
        println!(
            "YML_BENCH {}",
            serde_json::json!({"block":block,"depth":depth,"bytes":data.len(),
            "mib_s":16.0/sequential,"first_ms":first.unwrap(),"seek_p50_ms":seeks[12],"seek_p95_ms":seeks[23]})
        );
        writer.send(&Message::Bye { v: VERSION }).await.unwrap();
        tokio::time::timeout(Duration::from_secs(3), server)
            .await
            .unwrap()
            .unwrap()
            .unwrap();
        shared.catalog.lock().unwrap().remove("share");
    }
}
