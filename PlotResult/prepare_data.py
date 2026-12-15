"""Prepare the tables for Figures 1–7 from saved ODE and RC results."""
from pathlib import Path
import argparse, json, shutil, tempfile

HERE = Path(__file__).resolve().parent
import numpy as np
import h5py
from scipy.io import loadmat

def dictionary_refs(f, name):
    result = {}
    for ref in f[f[name][()]['kvvec']][()]:
        pair = f[ref][()]
        # JLD2 Dict{Int,...} stores integer keys directly; Dict{Any,...} uses references.
        stored_key = pair['first']
        key = f[stored_key][()] if isinstance(stored_key, h5py.Reference) else stored_key
        if np.isscalar(key) and np.issubdtype(type(key), np.integer):
            result[int(key)] = pair['second']
    return result

def overlap(a):
    """Compute overlap over occupied bins on a 50 × 50 grid clipped to [-1, 1]²."""
    counts = []
    for offset in (0, 2):
        j = np.clip(np.floor((a[:, offset] + 1) / 2 * 50).astype(int), 0, 49)
        i = np.clip(np.floor((a[:, offset+1] + 1) / 2 * 50).astype(int), 0, 49)
        counts.append(np.bincount(i * 50 + j, minlength=2500))
    n1, n2 = counts
    mask = (n1 + n2) > 0
    return 1 - np.mean(((n1[mask] - n2[mask]) / (n1[mask] + n2[mask])) ** 2)

def prepare_experiments(config_path):
    config_path = Path(config_path).resolve()
    cfg = json.loads(config_path.read_text(encoding='utf-8-sig'))
    src = (config_path.parent / cfg['source_dir']).resolve()
    data = (config_path.parent / cfg['data_dir']).resolve()
    if data == src:
        raise ValueError('Prepared tables and the source root must be different directories.')
    source_cfg = cfg['sources']
    sources = []
    tables = []

    def source(name):
        path = (src / name).resolve()
        # The source root may be data/, but inputs cannot be inside the output table directory.
        if path == data or data in path.parents:
            raise ValueError('An input file cannot be inside the prepared table directory.')
        if not path.is_file():
            raise FileNotFoundError(f'Missing {path}. Run the export cells in the corresponding experiment.')
        if path not in sources: sources.append(path)
        return path

    def mat(name):
        p = source(name)
        if h5py.is_hdf5(p):
            with h5py.File(p) as f:
                result = {}
                for key in f:
                    if key.startswith('#'): continue
                    ds = f[key]
                    if h5py.check_dtype(ref=ds.dtype):
                        result[key] = [f[r][()].ravel() for r in ds[()].flat]
                    else:
                        # MATLAB/Julia store multidimensional arrays with reversed HDF5 axes.
                        # Restore logical rows/columns; singleton vector axes can be removed.
                        result[key] = np.squeeze(ds[()].T)
                return result
        return loadmat(p, simplify_cells=True)

    data.mkdir(parents=True, exist_ok=True)
    # Validate all source mappings before replacing any prepared CSV.
    with tempfile.TemporaryDirectory(prefix='rcplot_prepare_') as temp:
        staging = Path(temp)
        def export(name, headers, columns, origin, notes):
            target = (data / name).resolve()
            if target.parent != data: raise ValueError('Prepared CSV names must be plain filenames.')
            arr = np.column_stack(columns)
            if len(arr) == 0: raise ValueError('Empty table: ' + name)
            np.savetxt(staging / name, arr, delimiter=',', header=','.join(headers), comments='', fmt='%.17g')
            tables.append(dict(file=name, rows=len(arr), columns=headers, source=origin, notes=notes))

        print('Preparing data for Figures 1–5...', flush=True)
        en = mat(source_cfg['energy_mat'])
        with h5py.File(source(source_cfg['energy_jld2'])) as f:
            params = f['physical_parameters'][()].T
            model_refs = dictionary_refs(f, 'reference_data')
            rc_refs = dictionary_refs(f, 'prediction_data')
            if not np.array_equal(np.atleast_2d(en['physical_parameters']), params):
                raise ValueError('Energy MAT and JLD2 parameter tables do not match.')
            mm, mr = [], []
            for k in range(1, len(params)+1):
                a, b = f[model_refs[k]][()], f[rc_refs[k]][()]
                if a.ndim != 2 or b.ndim != 2 or a.shape[1] != 4 or b.shape[1] != 4:
                    raise ValueError('Expected saved trajectories with four state columns.')
                if not np.isfinite(a).all() or not np.isfinite(b).all():
                    raise ValueError('Nonfinite trajectory; cannot calculate M.')
                mm.append(overlap(a)); mr.append(overlap(b))
        export(cfg['figure1']['file'], ['uab','u','M_model','M_rc','h_a_model','h_b_model','h_a_rc','h_b_rc'],
               [params[:,0],params[:,1],mm,mr,en['h1'],en['h2'],en['h1Pred'],en['h2Pred']],
               [source_cfg['energy_mat'],source_cfg['energy_jld2']],
               'Mean energies come from the full scan. M uses every sample on a 50 × 50 grid.')

        for method in ['model','rc']:
            name = source_cfg['sections_'+method]; d = mat(name)
            # Use the parameter labels stored in the MAT file.
            values = np.atleast_1d(d['parameter_values'])
            if not (len(values)==len(d['section_x'])==len(d['section_y'])):
                raise ValueError('Section parameter count does not match MAT cells.')
            groups = [np.column_stack([np.full(len(a),i+1),np.full(len(a),v),a,b])
                      for i,(v,a,b) in enumerate(zip(values,d['section_x'],d['section_y']))]
            export(cfg['figure2'][method], ['case','uab','S','theta'], np.concatenate(groups).T, [name],
                   'Each section point carries the coupling value from parameter_values.')

        name = source_cfg['critical']; d = mat(name)
        export(cfg['figure3']['file'], ['ln_distance_model','ln_deltaS_model','ln_distance_rc','ln_deltaS_rc'],
               [d[k] for k in ['log_arr','delta_s_arr','log_arr_rc','delta_s_arr_rc']], [name],
               'The table includes all natural logarithms. Plotting and fitting use only finite values.')

        for case in cfg['figure4']['cases']:
            names = [case['source_model'],case['source_rc']]
            a,b = [np.loadtxt(source(name),delimiter=',',ndmin=1) for name in names]
            if a.ndim!=1 or b.ndim!=1 or len(a)!=len(b): raise ValueError('Phase files require equal-length vectors.')
            dt = float(case['dt'])
            if dt <= 0: raise ValueError('Phase dt must be positive.')
            samples = np.arange(1,len(a)+1)
            export(case['file'], ['sample_1based','time_relative','phase_diff_model','phase_diff_rc'],
                   [samples,samples*dt,a,b],names,
                   f'Relative time uses the right endpoint of each interval with dt={dt}.')

        for method in ['model','rc']:
            name = source_cfg['order_'+method]; d = mat(name)
            # Step 5 columns: H1, H2, M, A, eta, rate_a, rate_b, T, omega, f.
            parameters = np.atleast_2d(d['physical_parameters'])
            values = np.atleast_2d(d['model_values' if method == 'model' else 'rc_values'])
            if values.shape != (len(parameters), 10):
                raise ValueError('Expected ten observable columns per parameter value.')
            if not np.allclose(parameters[:, 1], cfg['figure5']['u'], rtol=0, atol=1e-12):
                raise ValueError('The interaction strength in the order parameters differs from figure5.u.')
            uab, frequency, eta, period = parameters[:, 0], values[:, 9], values[:, 4], values[:, 7]
            export(cfg['figure5'][method], ['uab','f_1_over_T','eta','period'],
                   [uab, frequency, eta, period], [name],
                   'Frequency and phase drift come directly from Step 5.')
        for entry in tables:
            target = data / entry['file']; pending = target.with_suffix('.writing.csv')
            shutil.copyfile(staging/entry['file'],pending);pending.replace(target)
        (data/'source.json').write_text(json.dumps({
            'source_dir': str(src), 'files': [str(path.relative_to(src)) for path in sources],
            'tables': tables,
        }, ensure_ascii=False, indent=2), encoding='utf-8')
        print('Tables for Figures 1–5 saved in ', data, flush=True)

def prepare(config_path=HERE / 'config.json'):
    # Prepare the fixed-u results first, then read the Step 6 boundaries and fit.
    from prepare_linear import prepare_linear
    prepare_experiments(config_path)
    prepare_linear(config_path)


if __name__ == '__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--config',type=Path,default=HERE/'config.json')
    prepare(parser.parse_args().config)
