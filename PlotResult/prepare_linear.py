"""Copy the Step 6 boundary tables and fitted coefficients for plotting."""
from pathlib import Path
import argparse
import json
import shutil
import numpy as np

HERE = Path(__file__).resolve().parent


def prepare_linear(config_path=HERE / 'config.json'):
    config_path = Path(config_path).resolve()
    cfg = json.loads(config_path.read_text(encoding='utf-8-sig'))
    source = (config_path.parent / cfg['linear_data']['source_dir']).resolve()
    target = (config_path.parent / cfg['linear_data']['data_dir']).resolve()
    names = ['Boundaries_ODE.csv', 'Boundaries_RC.csv', 'Linear_fit.csv']
    for name in names:
        if not (source / name).is_file():
            raise FileNotFoundError(f'Missing {source / name}. Run Step 6 first.')

    # Check column names and counts to catch mismatched boundary and fit files.
    for method in ('ODE', 'RC'):
        points = np.genfromtxt(source / f'Boundaries_{method}.csv', delimiter=',',
                               names=True, encoding='utf-8-sig', ndmin=1)
        required = {'u', 'uc_negative', 'uc_positive', 'up_negative'}
        if len(points) == 0 or not required.issubset(points.dtype.names or ()):
            raise ValueError(f'Boundaries_{method}.csv needs at least one row and columns u, uc_negative, uc_positive, up_negative.')
        if method == 'RC':
            rc_points = points
    fit = np.genfromtxt(source / 'Linear_fit.csv', delimiter=',', names=True,
                        encoding='utf-8-sig', ndmin=1)
    if len(fit) != 1 or not {'intercept', 'slope', 'n'}.issubset(fit.dtype.names or ()):
        raise ValueError('Linear_fit.csv needs one row with intercept, slope, and n.')
    valid = np.isfinite(rc_points['uc_negative']) & np.isfinite(rc_points['up_negative'])
    if fit['n'][0] != valid.sum():
        raise ValueError('The fit count differs from the valid RC boundary count. Run Step 6 again.')

    target.mkdir(parents=True, exist_ok=True)
    for name in names:
        shutil.copyfile(source / name, target / name)
    print('Tables for Figures 6 and 7 saved in ', target)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--config', type=Path, default=HERE / 'config.json')
    prepare_linear(parser.parse_args().config)
