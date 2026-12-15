"""Prepare the plot tables and generate the selected figures in order."""
from pathlib import Path
import argparse
import importlib
from plot_common import HERE, PlotContext
from prepare_data import prepare, prepare_experiments
from prepare_linear import prepare_linear


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--config', type=Path, default=HERE / 'config.json')
    subset = parser.add_mutually_exclusive_group()
    subset.add_argument('--first-five', action='store_true', help='Prepare and draw Figures 1–5 only')
    subset.add_argument('--last-two', action='store_true', help='Prepare and draw Figures 6 and 7 only')
    args = parser.parse_args()
    config = args.config.resolve()
    # 1. Build the requested CSV tables from saved experiment results.
    if args.first_five:
        prepare_experiments(config)
        figures = range(1, 6)
    elif args.last_two:
        prepare_linear(config)
        figures = (6, 7)
    else:
        prepare(config)
        figures = range(1, 8)
    # 2. Each figure script reads its own tables.
    job = PlotContext(config)
    for i in figures:
        print(f'Drawing Figure {i}...', flush=True)
        importlib.import_module(f'plot_fig{i:02}').plot(job)
    job.finish()


if __name__ == '__main__':
    main()
