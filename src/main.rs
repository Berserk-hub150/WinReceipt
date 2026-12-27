use serde_json::{json, Value as V};
type Result<T> = std::result::Result<T, Box<dyn std::error::Error>>;
fn load(path: &str) -> Result<V> {
    let bytes = std::fs::read(path)?;
    Ok(serde_json::from_slice(
        bytes.strip_prefix(&[239, 187, 191]).unwrap_or(&bytes),
    )?)
}
fn main() -> Result<()> {
    let args = std::env::args().skip(1).collect::<Vec<_>>();
    if args.is_empty() || args[0] == "--help" {
        println!("{}", include_str!("../README.md"));
        return Ok(());
    }
    println!("{}", serde_json::to_string_pretty(&run(&args)?)?);
    Ok(())
}
fn changes(a: &V, b: &V) -> Result<Vec<V>> {
    let x = a["items"].as_object().ok_or("missing items")?;
    let y = b["items"].as_object().ok_or("missing items")?;
    let keys = x
        .keys()
        .chain(y.keys())
        .collect::<std::collections::BTreeSet<_>>();
    Ok(keys.into_iter().filter(|k|x.get(*k)!=y.get(*k)).map(|k|json!({"key":k,"action":if !x.contains_key(k){"added"}else if !y.contains_key(k){"removed"}else{"changed"},"from":x.get(k),"to":y.get(k)})).collect())
}
#[test]
fn diff() {
    let a = json!({"items":{"a":1,"b":2}});
    let b = json!({"items":{"a":2,"c":3}});
    assert_eq!(changes(&a, &b).unwrap().len(), 3);
    assert!(changes(&a, &a).unwrap().is_empty())
}
fn run(args: &[String]) -> Result<V> {
    let [before, after] = args else {
        return Err("expected before and after".into());
    };
    let rows = changes(&load(before)?, &load(after)?)?;
    let mut totals = std::collections::BTreeMap::new();
    for r in &rows {
        let key = r["key"].as_str().unwrap().split('/').next().unwrap();
        *totals.entry(key).or_insert(0) += 1;
    }
    Ok(
        json!({"observed_changes":totals,"receipt":rows,"warning":"Concurrent changes may be unrelated to the installation."}),
    )
}
