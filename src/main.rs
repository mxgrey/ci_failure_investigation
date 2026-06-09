
use std::collections::HashSet;

fn parse_deps<'a>(deps: &'a str) -> HashSet<&'a str> {
    deps
    .split('\n')
    .filter_map(|s| s.split('/').into_iter().next())
    .collect()
}

fn main() {
    let deps_remote_str = std::fs::read_to_string("remote_deps.txt").unwrap();
    let deps_remote = parse_deps(&deps_remote_str);

    let deps_local_str = std::fs::read_to_string("local_deps.txt").unwrap();
    let deps_local = parse_deps(&deps_local_str);

    let mut missing_deps = Vec::new();
    for dep in &deps_local {
        if !deps_remote.contains(dep) {
            missing_deps.push(*dep);
        }
    }
    println!("Remote is missing {} dependencies:\n{}", missing_deps.len(), missing_deps.join("\n"));

    println!("\n ------ \n");
    let mut missing_deps = Vec::new();
    for dep in &deps_remote {
        if !deps_local.contains(dep) {
            missing_deps.push(*dep);
        }
    }
    println!("Local is missing {} dependencies:\n{}", missing_deps.len(), missing_deps.join("\n"));
}
